// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class DartCadViewerLocalizationsHi extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get cancel => 'रद्द करें';

  @override
  String get create => 'बनाएँ';

  @override
  String get clear => 'साफ़ करें';

  @override
  String get layersTitle => 'लेयर';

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
  String get newLayer => 'नई लेयर';

  @override
  String get layersShowAll => 'सभी';

  @override
  String get layersShowNone => 'कोई नहीं';

  @override
  String get layersFilterHint => 'लेयर फ़िल्टर करें';

  @override
  String get noLayers => 'कोई लेयर नहीं';

  @override
  String get noLayersMatch => 'कोई लेयर मेल नहीं खाती';

  @override
  String get layerNameLabel => 'नाम';

  @override
  String get layerNameEmpty => 'नाम दर्ज करें';

  @override
  String get layerNameTaken => 'इस नाम की लेयर पहले से मौजूद है';

  @override
  String get currentLayerTooltip => 'वर्तमान लेयर: नए ऑब्जेक्ट यहाँ जाते हैं';

  @override
  String get lockedLayerTooltip => 'लॉक: चुनी नहीं जा सकती';

  @override
  String get showOnlyThisLayer => 'केवल यह लेयर दिखाएँ';

  @override
  String get makeLayerCurrent => 'वर्तमान बनाएँ';

  @override
  String get lockLayer => 'लॉक करें';

  @override
  String get unlockLayer => 'अनलॉक करें';

  @override
  String get layerColor => 'रंग';

  @override
  String get layerOptions => 'लेयर विकल्प';

  @override
  String get undoLayerColor => 'लेयर रंग';

  @override
  String get undoLockLayer => 'लेयर लॉक';

  @override
  String get undoUnlockLayer => 'लेयर अनलॉक';

  @override
  String get freezeLayer => 'फ़्रीज़ करें';

  @override
  String get thawLayer => 'अनफ़्रीज़ करें';

  @override
  String get renameLayer => 'नाम बदलें';

  @override
  String get deleteLayer => 'हटाएँ';

  @override
  String get deleteLayerBlocked =>
      'लेयर 0, वर्तमान लेयर और उपयोग में आने वाली लेयर हटाई नहीं जा सकतीं';

  @override
  String get frozenLayerTooltip => 'फ़्रीज़: इस पर रखे ब्लॉक सहित छिपी हुई';

  @override
  String get undoFreezeLayer => 'लेयर फ़्रीज़';

  @override
  String get undoThawLayer => 'लेयर अनफ़्रीज़';

  @override
  String get undoRenameLayer => 'लेयर का नाम बदलें';

  @override
  String get undoDeleteLayer => 'लेयर हटाएँ';

  @override
  String get undoLayerVisibility => 'लेयर दृश्यता';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'लाल';

  @override
  String get colorYellow => 'पीला';

  @override
  String get colorGreen => 'हरा';

  @override
  String get colorCyan => 'सियान';

  @override
  String get colorBlue => 'नीला';

  @override
  String get colorMagenta => 'मैजेंटा';

  @override
  String get colorWhite => 'सफ़ेद';

  @override
  String get colorGray => 'धूसर';

  @override
  String get colorLightGray => 'हल्का धूसर';

  @override
  String get linetypeContinuous => 'सतत';

  @override
  String get lineweightDefault => 'डिफ़ॉल्ट';

  @override
  String get modelSpace => 'मॉडल';

  @override
  String blockSpace(String name) {
    return 'ब्लॉक: $name';
  }

  @override
  String get formatUnknown => 'अज्ञात';

  @override
  String get osnapEndpoint => 'अंत बिंदु';

  @override
  String get osnapMidpoint => 'मध्य बिंदु';

  @override
  String get osnapCenter => 'केंद्र';

  @override
  String get osnapQuadrant => 'चतुर्थांश';

  @override
  String get osnapNode => 'नोड';

  @override
  String get osnapInsertion => 'इंसर्शन';

  @override
  String get osnapIntersection => 'प्रतिच्छेदन';

  @override
  String get osnapPerpendicular => 'लंब';

  @override
  String get osnapNearest => 'निकटतम';

  @override
  String polarReadout(String angle) {
    return 'पोलर $angle°';
  }

  @override
  String get entityLine => 'रेखा';

  @override
  String get entityPoint => 'बिंदु';

  @override
  String get entityCircle => 'वृत्त';

  @override
  String get entityArc => 'चाप';

  @override
  String get entityEllipse => 'दीर्घवृत्त';

  @override
  String get entityPolyline => 'पॉलीलाइन';

  @override
  String get entity3dPolyline => '3D पॉलीलाइन';

  @override
  String get entitySolid => 'सॉलिड';

  @override
  String get entity3dFace => '3D फ़ेस';

  @override
  String get entitySpline => 'स्प्लाइन';

  @override
  String get entityText => 'टेक्स्ट';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'डाइमेंशन';

  @override
  String get entityBlockReference => 'ब्लॉक रेफ़रेंस';

  @override
  String get entityViewport => 'व्यूपोर्ट';

  @override
  String get entityHatch => 'हैच';

  @override
  String get entityLeader => 'लीडर';

  @override
  String get entityImage => 'छवि';

  @override
  String get entityWipeout => 'वाइपआउट';

  @override
  String get entityMultiline => 'मल्टीलाइन';

  @override
  String get entityConstructionLine => 'निर्माण रेखा';

  @override
  String get entityRay => 'किरण';

  @override
  String get entityTolerance => 'सहनशीलता';

  @override
  String get entityAttributeDefinition => 'एट्रिब्यूट परिभाषा';

  @override
  String get commandLine => 'रेखा';

  @override
  String get commandPolyline => 'पॉलीलाइन';

  @override
  String get commandCircle => 'वृत्त';

  @override
  String get commandArc => 'चाप';

  @override
  String get commandRectangle => 'आयत';

  @override
  String get commandText => 'टेक्स्ट';

  @override
  String get commandAttribute => 'एट्रिब्यूट';

  @override
  String get commandBlock => 'ब्लॉक';

  @override
  String get commandInsert => 'ब्लॉक डालें';

  @override
  String get commandEditBlock => 'ब्लॉक संपादित करें';

  @override
  String get commandUpdateAttributes => 'एट्रिब्यूट अपडेट करें';

  @override
  String get commandPoint => 'बिंदु';

  @override
  String get commandPolygon => 'बहुभुज';

  @override
  String get commandDimension => 'डाइमेंशन';

  @override
  String get commandHatch => 'हैच';

  @override
  String get commandMove => 'मूव';

  @override
  String get commandCut => 'काटें';

  @override
  String get commandCopyBase => 'आधार बिंदु के साथ कॉपी करें';

  @override
  String get commandPaste => 'पेस्ट';

  @override
  String get commandPasteOriginal => 'मूल निर्देशांकों पर पेस्ट करें';

  @override
  String get keywordOriginal => 'मूल';

  @override
  String get noteClipboardEmpty => 'कुछ भी कॉपी नहीं किया गया है';

  @override
  String get helpCopyclip => 'ऑब्जेक्ट क्लिपबोर्ड पर कॉपी करें';

  @override
  String get helpCutclip => 'ऑब्जेक्ट क्लिपबोर्ड पर ले जाएँ';

  @override
  String get helpCopybase =>
      'आधार बिंदु के साथ ऑब्जेक्ट क्लिपबोर्ड पर कॉपी करें';

  @override
  String get helpPasteclip => 'कॉपी की गई चीज़ें पॉइंटर पर पेस्ट करें';

  @override
  String get helpPasteorig => 'कॉपी की गई चीज़ें उनकी मूल जगह पर पेस्ट करें';

  @override
  String get commandCopy => 'कॉपी';

  @override
  String get commandRotate => 'घुमाएँ';

  @override
  String get commandScale => 'स्केल';

  @override
  String get commandMirror => 'मिरर';

  @override
  String get commandOffset => 'ऑफ़सेट';

  @override
  String get commandStretch => 'स्ट्रेच';

  @override
  String get commandTrim => 'ट्रिम';

  @override
  String get commandExtend => 'एक्सटेंड';

  @override
  String get commandFillet => 'फ़िलेट';

  @override
  String get commandChamfer => 'चैम्फर';

  @override
  String get commandBreak => 'ब्रेक';

  @override
  String get commandArray => 'ऐरे';

  @override
  String get commandJoin => 'जॉइन';

  @override
  String get commandExplode => 'एक्सप्लोड';

  @override
  String get commandMatchProperties => 'गुण मिलाएँ';

  @override
  String get commandErase => 'मिटाएँ';

  @override
  String get helpLine => 'रेखा खंड बनाएँ';

  @override
  String get helpPline => 'पॉलीलाइन बनाएँ';

  @override
  String get helpCircle => 'केंद्र और त्रिज्या से वृत्त';

  @override
  String get helpArc => 'तीन बिंदुओं से होकर चाप';

  @override
  String get helpRectang => 'दो कोनों से आयत';

  @override
  String get helpEllipse => 'अक्षों से दीर्घवृत्त';

  @override
  String get helpPolygon => 'केंद्र या भुजा से सम बहुभुज';

  @override
  String get helpText => 'एक-पंक्ति टेक्स्ट';

  @override
  String get helpMtext => 'बॉक्स में लपेटा गया कई पंक्तियों का टेक्स्ट';

  @override
  String get helpPoint => 'बिंदु';

  @override
  String get helpAttdef =>
      'टेक्स्ट जिसका मान ब्लॉक के हर रेफ़रेंस में अलग होता है';

  @override
  String get helpBlock => 'ऑब्जेक्ट से ब्लॉक बनाएँ, जिसे बार-बार डाला जा सके';

  @override
  String get helpInsert => 'ब्लॉक डालें';

  @override
  String get helpBedit => 'ब्लॉक को हर उस जगह बदलें जहाँ वह रखा गया है';

  @override
  String get helpBclose => 'संपादित किए जा रहे ब्लॉक से बाहर निकलें';

  @override
  String get helpAttsync =>
      'रखे गए ब्लॉक को उनके ब्लॉक के मौजूदा एट्रिब्यूट दें';

  @override
  String get helpDimlinear => 'क्षैतिज या ऊर्ध्वाधर डाइमेंशन';

  @override
  String get helpDimaligned => 'दो बिंदुओं के संरेखित डाइमेंशन';

  @override
  String get helpHatch => 'किसी क्षेत्र या बंद ऑब्जेक्ट को भरें';

  @override
  String get helpStretch => 'क्रॉसिंग विंडो के अंदर के बिंदु खींचें';

  @override
  String get helpMatchprop => 'एक ऑब्जेक्ट के गुण दूसरों पर कॉपी करें';

  @override
  String get helpJoin => 'जुड़ी हुई रेखाएँ, चाप और पॉलीलाइन जोड़ें';

  @override
  String get helpMove => 'ऑब्जेक्ट खिसकाएँ';

  @override
  String get helpCopy => 'ऑब्जेक्ट कॉपी करें';

  @override
  String get helpRotate => 'ऑब्जेक्ट घुमाएँ';

  @override
  String get helpScale => 'ऑब्जेक्ट स्केल करें';

  @override
  String get helpMirror => 'ऑब्जेक्ट मिरर करें';

  @override
  String get helpOffset => 'रेखा, वृत्त, चाप और पॉलीलाइन ऑफ़सेट करें';

  @override
  String get helpTrim => 'ऑब्जेक्ट को प्रतिच्छेदन पर ट्रिम करें';

  @override
  String get helpExtend =>
      'रेखाओं, चापों और पॉलीलाइनों को निकटतम सीमा तक बढ़ाएँ';

  @override
  String get helpFillet =>
      'रेखाओं, चापों, वृत्तों या पॉलीलाइन खंडों के बीच का कोना गोल या नुकीला करें';

  @override
  String get helpChamfer => 'दो रेखाओं के बीच का कोना तिरछा काटें';

  @override
  String get helpBreak => 'ऑब्जेक्ट का हिस्सा हटाएँ या उसे विभाजित करें';

  @override
  String get helpExplode => 'ब्लॉक और पॉलीलाइन को उनके भागों में तोड़ें';

  @override
  String get helpArray => 'ऑब्जेक्ट को पंक्तियों और स्तंभों में कॉपी करें';

  @override
  String get helpArraypolar => 'ऑब्जेक्ट को केंद्र के चारों ओर कॉपी करें';

  @override
  String get helpErase => 'ऑब्जेक्ट मिटाएँ';

  @override
  String get helpUndo => 'अंतिम बदलाव पूर्ववत करें';

  @override
  String get helpRedo => 'फिर से करें';

  @override
  String get helpZoom => 'एक्सटेंट्स या विंडो तक ज़ूम करें';

  @override
  String get helpDist => 'दूरी मापें';

  @override
  String get promptFirstPoint => 'पहला बिंदु निर्दिष्ट करें';

  @override
  String get promptNextPoint => 'अगला बिंदु निर्दिष्ट करें';

  @override
  String get promptStartPoint => 'प्रारंभ बिंदु निर्दिष्ट करें';

  @override
  String get promptCenterPoint => 'केंद्र बिंदु निर्दिष्ट करें';

  @override
  String get promptRadius =>
      'त्रिज्या निर्दिष्ट करें (मान टाइप करें या बिंदु चुनें)';

  @override
  String get promptArcStart => 'चाप का प्रारंभ बिंदु निर्दिष्ट करें';

  @override
  String get promptArcSecond => 'चाप का दूसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptArcEnd => 'चाप का अंत बिंदु निर्दिष्ट करें';

  @override
  String get promptFirstCorner => 'पहला कोना निर्दिष्ट करें';

  @override
  String get promptOtherCorner =>
      'दूसरा कोना निर्दिष्ट करें (या @चौड़ाई,ऊँचाई)';

  @override
  String get promptEllipseAxisStart => 'अक्ष का अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptEllipseAxisEnd => 'अक्ष का दूसरा अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptEllipseCenter => 'दीर्घवृत्त का केंद्र निर्दिष्ट करें';

  @override
  String get promptEllipseOther => 'दूसरे अक्ष की दूरी निर्दिष्ट करें';

  @override
  String promptPolygonSides(String count) {
    return 'भुजाओं की संख्या दर्ज करें <$count>';
  }

  @override
  String get promptPolygonCenter => 'बहुभुज का केंद्र निर्दिष्ट करें';

  @override
  String get promptPolygonFit => 'वृत्त के अंदर या बाहर? <अंदर>';

  @override
  String get promptPolygonEdgeStart =>
      'भुजा का पहला अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptPolygonEdgeEnd => 'भुजा का दूसरा अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptPoint => 'एक बिंदु निर्दिष्ट करें';

  @override
  String get promptTextStart => 'टेक्स्ट का प्रारंभ बिंदु निर्दिष्ट करें';

  @override
  String promptTextHeight(String height) {
    return 'ऊँचाई निर्दिष्ट करें <$height>';
  }

  @override
  String get promptTextRotation => 'टेक्स्ट का घूर्णन कोण निर्दिष्ट करें <0>';

  @override
  String promptTextStyle(String name) {
    return 'टेक्स्ट शैली का नाम दर्ज करें <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '$name नाम की कोई टेक्स्ट शैली नहीं है';
  }

  @override
  String get promptEnterText => 'टेक्स्ट दर्ज करें';

  @override
  String get promptAttributeTag =>
      'एट्रिब्यूट का टैग दर्ज करें (नाम, बिना स्पेस के)';

  @override
  String get promptAttributeQuestion =>
      'ब्लॉक डालते समय पूछा जाने वाला प्रश्न दर्ज करें, या बिना प्रश्न के लिए Enter दबाएँ';

  @override
  String get promptAttributeDefault =>
      'डिफ़ॉल्ट मान दर्ज करें, या बिना मान के लिए Enter दबाएँ';

  @override
  String get promptBlockName => 'ब्लॉक के लिए नाम दर्ज करें';

  @override
  String promptRedefineBlock(String name) {
    return 'ब्लॉक \"$name\" पहले से मौजूद है। इसे हर जगह बदलें? <नहीं>';
  }

  @override
  String get promptInsertName => 'डाले जाने वाले ब्लॉक का नाम दर्ज करें';

  @override
  String get promptEditBlock => 'संपादित किए जाने वाले ब्लॉक का नाम दर्ज करें';

  @override
  String get promptSyncBlock =>
      'उस ब्लॉक का नाम दर्ज करें जिसके रेफ़रेंस अपडेट करने हैं';

  @override
  String get promptInsertionPoint => 'इन्सर्शन पॉइंट निर्दिष्ट करें';

  @override
  String get promptMtextCorner =>
      'सामने का कोना निर्दिष्ट करें (या चौड़ाई टाइप करें)';

  @override
  String get promptMtextNext =>
      'अगली पंक्ति दर्ज करें (समाप्त करने के लिए Enter)';

  @override
  String get promptSelectObjects => 'ऑब्जेक्ट चुनें';

  @override
  String get promptBasePoint => 'आधार बिंदु निर्दिष्ट करें';

  @override
  String get promptSecondPoint => 'दूसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptSecondPointOrEnter =>
      'दूसरा बिंदु निर्दिष्ट करें (समाप्त करने के लिए Enter)';

  @override
  String get promptRotationAngle => 'घूर्णन कोण निर्दिष्ट करें';

  @override
  String get promptScaleFactor => 'स्केल फ़ैक्टर निर्दिष्ट करें';

  @override
  String get promptMirrorFirst => 'मिरर रेखा का पहला बिंदु निर्दिष्ट करें';

  @override
  String get promptMirrorSecond => 'मिरर रेखा का दूसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptEraseSource => 'स्रोत ऑब्जेक्ट मिटाएँ? <नहीं>';

  @override
  String get promptOffsetDistance => 'ऑफ़सेट दूरी निर्दिष्ट करें';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'ऑफ़सेट दूरी निर्दिष्ट करें <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'ऑफ़सेट करने के लिए ऑब्जेक्ट चुनें (समाप्त करने के लिए Enter)';

  @override
  String get promptOffsetSide => 'ऑफ़सेट की ओर एक बिंदु निर्दिष्ट करें';

  @override
  String get promptTrimSelect =>
      'ट्रिम करने के लिए ऑब्जेक्ट चुनें (समाप्त करने के लिए Enter)';

  @override
  String get promptExtendSelect =>
      'बढ़ाने के लिए ऑब्जेक्ट चुनें (समाप्त करने के लिए Enter)';

  @override
  String promptFilletRadius(String radius) {
    return 'फ़िलेट त्रिज्या निर्दिष्ट करें <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'पहला ऑब्जेक्ट चुनें (त्रिज्या $radius)';
  }

  @override
  String get promptFilletSecond => 'दूसरा ऑब्जेक्ट चुनें';

  @override
  String get promptChamferSecond => 'दूसरी रेखा चुनें';

  @override
  String promptChamferDistance1(String distance) {
    return 'पहली चैम्फर दूरी निर्दिष्ट करें <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'दूसरी चैम्फर दूरी निर्दिष्ट करें <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'पहली रेखा चुनें (दूरियाँ $first, $second)';
  }

  @override
  String get promptBreakSelect => 'ब्रेक करने के लिए ऑब्जेक्ट चुनें';

  @override
  String get promptBreakFirst => 'पहला ब्रेक बिंदु निर्दिष्ट करें';

  @override
  String get promptBreakSecond =>
      'दूसरा ब्रेक बिंदु निर्दिष्ट करें (@ बिना अंतराल के विभाजित करता है)';

  @override
  String get promptArrayRows => 'पंक्तियों की संख्या दर्ज करें <1>';

  @override
  String get promptArrayColumns => 'स्तंभों की संख्या दर्ज करें <4>';

  @override
  String get promptArrayRowGap => 'पंक्तियों के बीच की दूरी निर्दिष्ट करें';

  @override
  String get promptArrayColumnGap => 'स्तंभों के बीच की दूरी निर्दिष्ट करें';

  @override
  String get promptPolarCenter => 'ऐरे का केंद्र बिंदु निर्दिष्ट करें';

  @override
  String get promptPolarCount => 'आइटम की संख्या दर्ज करें <6>';

  @override
  String get promptPolarAngle => 'भरने का कोण निर्दिष्ट करें <360>';

  @override
  String get promptDimFirst =>
      'पहली एक्सटेंशन लाइन का मूल बिंदु निर्दिष्ट करें';

  @override
  String get promptDimSecond =>
      'दूसरी एक्सटेंशन लाइन का मूल बिंदु निर्दिष्ट करें';

  @override
  String get promptDimLocation => 'डाइमेंशन लाइन का स्थान निर्दिष्ट करें';

  @override
  String promptHatchPick(String pattern) {
    return 'हैच करने के लिए क्षेत्र के अंदर क्लिक करें ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'बंद सीमाएँ चुनें, हैच के लिए Enter ($pattern)';
  }

  @override
  String get promptStretchFirst => 'क्रॉसिंग विंडो का पहला कोना निर्दिष्ट करें';

  @override
  String get promptStretchOpposite => 'सामने का कोना निर्दिष्ट करें';

  @override
  String get promptMatchSource => 'स्रोत ऑब्जेक्ट चुनें';

  @override
  String get promptMatchDestination =>
      'लक्ष्य ऑब्जेक्ट चुनें (समाप्त करने के लिए Enter)';

  @override
  String get keywordClose => 'बंद करें';

  @override
  String get keywordUndo => 'पूर्ववत';

  @override
  String get keywordYes => 'हाँ';

  @override
  String get keywordNo => 'नहीं';

  @override
  String get keywordRadius => 'त्रिज्या';

  @override
  String get keywordCenter => 'केंद्र';

  @override
  String get keywordEdge => 'भुजा';

  @override
  String get keywordInscribed => 'अंदर';

  @override
  String get keywordCircumscribed => 'बाहर';

  @override
  String get keywordHeight => 'ऊँचाई';

  @override
  String get keywordDistance => 'दूरी';

  @override
  String get keywordFirst => 'पहला बिंदु';

  @override
  String get keywordSolid => 'सॉलिड';

  @override
  String get keywordLines => 'रेखाएँ';

  @override
  String get keywordCross => 'क्रॉस';

  @override
  String get noteOffsetNothing => 'उस दूरी पर ऑब्जेक्ट का कुछ भी नहीं बचता।';

  @override
  String get noteNoBoundary => 'उस दिशा में कोई सीमा नहीं है।';

  @override
  String get noteNoCuttingEdge => 'ऑब्जेक्ट किसी कटिंग एज को नहीं काटता।';

  @override
  String get noteFilletUnsupported =>
      'FILLET रेखाओं, चापों, वृत्तों और 2D पॉलीलाइनों पर काम करता है।';

  @override
  String get noteFilletFailed => 'उस त्रिज्या का फ़िलेट वहाँ नहीं बैठता।';

  @override
  String get noteChamferFailed =>
      'रेखाएँ समानांतर हैं या उन दूरियों के लिए बहुत छोटी हैं।';

  @override
  String get noteBreakUnsupported =>
      'BREAK रेखाओं, चापों, वृत्तों, दीर्घवृत्तों और पॉलीलाइनों पर काम करता है।';

  @override
  String get noteBreakFailed =>
      'उन बिंदुओं के बीच ब्रेक करने के लिए कुछ नहीं है।';

  @override
  String get noteNothingExplodes => 'चयन में कुछ भी एक्सप्लोड नहीं होता।';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ऑब्जेक्ट एक्सप्लोड नहीं हो सके।',
      one: '$countString ऑब्जेक्ट एक्सप्लोड नहीं हो सका।',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'चुने गए ऑब्जेक्ट किसी बंद क्षेत्र को नहीं घेरते।';

  @override
  String get noteHatchNoArea => 'उस बिंदु के चारों ओर कोई बंद क्षेत्र नहीं है।';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'बाउंड्री में गैप: $countString। सबसे चौड़ा $size, $point पर।',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'चयन में कुछ भी सिरे से सिरा नहीं जुड़ता।';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ऑब्जेक्ट को पॉलीलाइन में जोड़ा गया।',
      one: '$countString ऑब्जेक्ट को पॉलीलाइन में जोड़ा गया।',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'यह ब्लॉक का नाम नहीं हो सकता।';

  @override
  String noteBlockInItself(String name) {
    return 'ब्लॉक \"$name\" स्वयं को शामिल नहीं कर सकता।';
  }

  @override
  String get noteNoBlocks =>
      'इस ड्रॉइंग में कोई ब्लॉक नहीं है। BLOCK से एक बनाएँ।';

  @override
  String noteNoSuchBlock(String name) {
    return '\"$name\" नाम का कोई ब्लॉक नहीं है।';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ब्लॉक रेफ़रेंस अपडेट किए गए।',
      zero: 'अपडेट करने के लिए कुछ नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'कमांड: $name';
  }

  @override
  String get historyCancel => '*रद्द*';

  @override
  String historyUndid(String label) {
    return 'पूर्ववत किया: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'अज्ञात कमांड \"$name\"।';
  }

  @override
  String historyInvalidInput(String input) {
    return 'अमान्य इनपुट \"$input\"।';
  }

  @override
  String get undoEdit => 'संपादन';

  @override
  String get undoAdd => 'जोड़ें';

  @override
  String get undoProperties => 'गुण';

  @override
  String get undoGripEdit => 'ग्रिप संपादन';

  @override
  String get promptAreaObject => 'बंद ऑब्जेक्ट चुनें';

  @override
  String get keywordObject => 'ऑब्जेक्ट';

  @override
  String noteArea(String area, String perimeter) {
    return 'क्षेत्रफल $area, परिमाप $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'कुल क्षेत्रफल $area';
  }

  @override
  String get noteAreaNotClosed =>
      'यह ऑब्जेक्ट बंद नहीं है, इसलिए इसका क्षेत्रफल नहीं है।';

  @override
  String get helpArea => 'क्षेत्रफल और परिमाप मापें';

  @override
  String get helpFind => 'ड्रॉइंग में टेक्स्ट खोजें';

  @override
  String get findHint => 'टेक्स्ट खोजें';

  @override
  String get findNoMatches => 'कोई मिलान नहीं';

  @override
  String get findPrevious => 'पिछला मिलान (Shift+Enter)';

  @override
  String get findNext => 'अगला मिलान (Enter)';

  @override
  String get findClose => 'बंद करें (Esc)';

  @override
  String get keywordAngle => 'कोण';

  @override
  String get keywordDiameter => 'व्यास';

  @override
  String get keywordDirection => 'दिशा';

  @override
  String get keywordHalfwidth => 'आधी चौड़ाई';

  @override
  String get keywordLength => 'लंबाई';

  @override
  String get keywordPoints => 'बिंदु';

  @override
  String get keywordReference => 'संदर्भ';

  @override
  String get keywordSecond => 'दूसरा बिंदु';

  @override
  String get keywordWidth => 'चौड़ाई';

  @override
  String get promptCircleFirst => 'वृत्त पर पहला बिंदु निर्दिष्ट करें';

  @override
  String get promptCircleSecond => 'वृत्त पर दूसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptCircleThird => 'वृत्त पर तीसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptDiameter =>
      'व्यास निर्दिष्ट करें (मान टाइप करें या बिंदु चुनें)';

  @override
  String get promptDiameterFirst => 'व्यास का पहला अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptDiameterSecond =>
      'व्यास का दूसरा अंतिम बिंदु निर्दिष्ट करें';

  @override
  String promptWidthStart(String width) {
    return 'आरंभिक चौड़ाई निर्दिष्ट करें <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'अंतिम चौड़ाई निर्दिष्ट करें <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'आरंभिक आधी चौड़ाई निर्दिष्ट करें <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'अंतिम आधी चौड़ाई निर्दिष्ट करें <$width>';
  }

  @override
  String get promptSegmentLength => 'खंड की लंबाई निर्दिष्ट करें';

  @override
  String get promptArcAngle => 'चाप का कोण निर्दिष्ट करें';

  @override
  String get promptArcRadius => 'चाप की त्रिज्या निर्दिष्ट करें';

  @override
  String get promptArcDirection => 'चाप की आरंभिक दिशा निर्दिष्ट करें';

  @override
  String get promptChordLength => 'जीवा की लंबाई निर्दिष्ट करें';

  @override
  String get promptChordDirection => 'जीवा की दिशा निर्दिष्ट करें';

  @override
  String get promptReferenceAngle => 'संदर्भ कोण निर्दिष्ट करें <0>';

  @override
  String get promptReferenceLength => 'संदर्भ लंबाई निर्दिष्ट करें <1>';

  @override
  String get promptNewAngle => 'नया कोण निर्दिष्ट करें';

  @override
  String get promptNewLength => 'नई लंबाई निर्दिष्ट करें';

  @override
  String notePolylineWidth(String width) {
    return 'वर्तमान रेखा चौड़ाई $width है';
  }

  @override
  String get keywordAll => 'सभी';

  @override
  String get keywordLast => 'अंतिम';

  @override
  String get keywordPrevious => 'पिछला';

  @override
  String get keywordExtents => 'एक्सटेंट्स';

  @override
  String get promptZoom => 'बॉक्स खींचें, या 2x जैसा स्केल लिखें';

  @override
  String get keywordFence => 'फ़ेंस';

  @override
  String get keywordBase => 'आधार';

  @override
  String get keywordExit => 'बाहर निकलें';

  @override
  String get promptStretchPoint => 'स्ट्रेच बिंदु निर्दिष्ट करें';

  @override
  String get promptRemoveObjects => 'चयन से हटाने के लिए ऑब्जेक्ट चुनें';

  @override
  String get commandLengthen => 'लंबाई बदलें';

  @override
  String get commandDivide => 'विभाजित करें';

  @override
  String get commandMeasure => 'मापें';

  @override
  String get commandAlign => 'संरेखित करें';

  @override
  String get helpLengthen => 'रेखाओं, चापों और पॉलीलाइनों की लंबाई बदलें';

  @override
  String get helpDivide => 'ऑब्जेक्ट के बराबर भागों के बीच बिंदु रखें';

  @override
  String get helpMeasure => 'ऑब्जेक्ट पर बराबर दूरी पर बिंदु रखें';

  @override
  String get helpAlign =>
      'ऑब्जेक्ट को बिंदुओं से मिलाने के लिए खिसकाएँ और घुमाएँ';

  @override
  String get keywordDelta => 'अंतर';

  @override
  String get keywordDynamic => 'गतिशील';

  @override
  String get keywordPercent => 'प्रतिशत';

  @override
  String get keywordTotal => 'कुल';

  @override
  String get promptLengthenFirst =>
      'लंबाई बदलने का तरीका चुनें, या लंबाई देखने के लिए ऑब्जेक्ट चुनें';

  @override
  String get promptLengthenSelect =>
      'बदलने के लिए ऑब्जेक्ट चुनें (समाप्त करने के लिए Enter)';

  @override
  String get promptLengthenEnd => 'नया अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptLengthenDelta => 'लंबाई में बदलाव दर्ज करें';

  @override
  String get promptLengthenDeltaAngle => 'कोण में बदलाव दर्ज करें';

  @override
  String get promptLengthenPercent => 'वर्तमान लंबाई का प्रतिशत दर्ज करें';

  @override
  String get promptLengthenTotal => 'कुल लंबाई दर्ज करें';

  @override
  String get promptLengthenTotalAngle => 'कुल कोण दर्ज करें';

  @override
  String noteLength(String length) {
    return 'लंबाई $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'लंबाई $length, चाप का कोण $angle';
  }

  @override
  String get noteLengthenFailed => 'ऑब्जेक्ट की लंबाई इतनी नहीं हो सकती';

  @override
  String get noteLengthenUnsupported =>
      'केवल रेखाएँ, चाप और खुली पॉलीलाइन लंबी की जा सकती हैं';

  @override
  String get noteLengthenArcsOnly => 'केवल चाप कोण से लंबे किए जा सकते हैं';

  @override
  String get promptDivideSelect => 'विभाजित करने के लिए ऑब्जेक्ट चुनें';

  @override
  String get promptDivideCount => 'खंडों की संख्या दर्ज करें';

  @override
  String get promptMeasureSelect => 'मापने के लिए ऑब्जेक्ट चुनें';

  @override
  String get promptMeasureStep => 'खंड की लंबाई दर्ज करें';

  @override
  String get noteDivideUnsupported => 'उस ऑब्जेक्ट पर बिंदु नहीं रखे जा सकते';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'जोड़े गए बिंदु: $countString';
  }

  @override
  String get promptAlignFrom1 => 'पहला स्रोत बिंदु निर्दिष्ट करें';

  @override
  String get promptAlignTo1 => 'पहला गंतव्य बिंदु निर्दिष्ट करें';

  @override
  String get promptAlignFrom2 =>
      'दूसरा स्रोत बिंदु निर्दिष्ट करें (केवल खिसकाने के लिए Enter)';

  @override
  String get promptAlignTo2 => 'दूसरा गंतव्य बिंदु निर्दिष्ट करें';

  @override
  String get promptAlignFrom3 =>
      'तीसरा स्रोत बिंदु निर्दिष्ट करें (जारी रखने के लिए Enter)';

  @override
  String get promptAlignTo3 => 'तीसरा गंतव्य बिंदु निर्दिष्ट करें';

  @override
  String get promptAlignScale =>
      'संरेखण बिंदुओं के अनुसार ऑब्जेक्ट स्केल करें? <नहीं>';

  @override
  String get helpMview => 'लेआउट पर व्यूपोर्ट में मॉडल दिखाएँ';

  @override
  String get keywordFit => 'फ़िट';

  @override
  String get noteViewportOnLayout =>
      'व्यूपोर्ट लेआउट पर बनते हैं। पहले कोई लेआउट खोलें।';

  @override
  String get commandSelectSimilar => 'समान चुनें';

  @override
  String get commandIsolateObjects => 'ऑब्जेक्ट अलग दिखाएँ';

  @override
  String get commandHideObjects => 'ऑब्जेक्ट छिपाएँ';

  @override
  String get commandShowHidden => 'छिपे ऑब्जेक्ट दिखाएँ';

  @override
  String get helpSelectSimilar => 'चुने गए ऑब्जेक्ट जैसे ऑब्जेक्ट चुनें';

  @override
  String get helpIsolateObjects => 'चुने गए ऑब्जेक्ट को छोड़कर सब छिपाएँ';

  @override
  String get helpLayiso => 'केवल चुने गए ऑब्जेक्ट की लेयर दिखाएँ';

  @override
  String get helpLayuniso => 'LAYISO द्वारा छिपाई या लॉक की गई लेयर वापस लाएँ';

  @override
  String get helpLayoff => 'चुने गए ऑब्जेक्ट की लेयर बंद करें';

  @override
  String get keywordSettings => 'सेटिंग';

  @override
  String get keywordOff => 'बंद';

  @override
  String promptSimilarBy(String properties) {
    return 'समान प्रकार और: $properties';
  }

  @override
  String get promptLayisoOthers => 'अन्य लेयर';

  @override
  String get noteNothingHidden => 'कोई ऑब्जेक्ट छिपा नहीं है';

  @override
  String get noteNoIsolatedLayers => 'वापस लाने के लिए कोई लेयर नहीं';

  @override
  String get keywordLayer => 'लेयर';

  @override
  String get keywordColor => 'रंग';

  @override
  String get keywordLinetype => 'लाइनटाइप';

  @override
  String get keywordLineweight => 'लाइनवेट';

  @override
  String get keywordName => 'नाम';

  @override
  String get keywordLock => 'लॉक करें';

  @override
  String get commandDonut => 'डोनट';

  @override
  String get helpSpline => 'बिंदुओं से होकर चिकना वक्र';

  @override
  String get helpXline => 'बिना सिरों वाली निर्माण रेखा';

  @override
  String get helpRay => 'एक बिंदु से शुरू होकर कभी न खत्म होने वाली रेखा';

  @override
  String get helpDonut => 'भरा हुआ छल्ला या डिस्क';

  @override
  String get helpList => 'ऑब्जेक्ट की लेयर, स्थिति और आकार बताएँ';

  @override
  String get helpId => 'बिंदु के निर्देशांक बताएँ';

  @override
  String get helpCal => 'गणना करें';

  @override
  String get promptExpression => 'गणना लिखें';

  @override
  String get keywordHorizontal => 'क्षैतिज';

  @override
  String get keywordVertical => 'ऊर्ध्वाधर';

  @override
  String get keywordBisect => 'समद्विभाजक';

  @override
  String get keywordThrough => 'बिंदु से होकर';

  @override
  String get keywordMethod => 'विधि';

  @override
  String get keywordFitPoints => 'फ़िट';

  @override
  String get keywordControl => 'नियंत्रण';

  @override
  String get promptThroughPoint => 'जिस बिंदु से गुज़रना है उसे निर्दिष्ट करें';

  @override
  String get promptXlineAngle => 'रेखा का कोण दर्ज करें <0>';

  @override
  String get promptSelectLine => 'एक सीधी रेखा चुनें';

  @override
  String get promptAngleVertex => 'कोण का शीर्ष बिंदु निर्दिष्ट करें';

  @override
  String get promptAngleStart => 'कोण का आरंभ बिंदु निर्दिष्ट करें';

  @override
  String get promptAngleEnd => 'कोण का अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptOffsetOrThrough =>
      'ऑफ़सेट दूरी निर्दिष्ट करें <बिंदु से होकर>';

  @override
  String get noteNotALine => 'वह ऑब्जेक्ट सीधी रेखा नहीं है';

  @override
  String get promptSplineMethod =>
      'फ़िट बिंदुओं से होकर बनाएँ या नियंत्रण बिंदुओं से?';

  @override
  String get promptFirstControlPoint => 'पहला नियंत्रण बिंदु निर्दिष्ट करें';

  @override
  String get promptNextControlPoint => 'अगला नियंत्रण बिंदु निर्दिष्ट करें';

  @override
  String get promptStartTangent =>
      'आरंभिक स्पर्शरेखा निर्दिष्ट करें (स्वाभाविक सिरे के लिए Enter)';

  @override
  String get promptEndTangent =>
      'अंतिम स्पर्शरेखा निर्दिष्ट करें (स्वाभाविक सिरे के लिए Enter)';

  @override
  String promptDonutInner(String diameter) {
    return 'भीतरी व्यास निर्दिष्ट करें <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'बाहरी व्यास निर्दिष्ट करें <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'डोनट का केंद्र निर्दिष्ट करें (समाप्त करने के लिए Enter)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ऑब्जेक्ट: $countString, कुल लंबाई $length';
  }

  @override
  String get helpDimradius => 'वृत्त या चाप की त्रिज्या';

  @override
  String get helpDimdiameter => 'वृत्त या चाप का व्यास';

  @override
  String get helpDimangular => 'रेखाओं के बीच, चाप का या शीर्ष पर कोण';

  @override
  String get helpDimordinate => 'बिंदु का X या Y निर्देशांक';

  @override
  String get helpDimcontinue => 'पिछले डाइमेंशन से आगे क्रम में डाइमेंशन';

  @override
  String get helpDimbaseline => 'पिछले डाइमेंशन के समान आरंभ से डाइमेंशन';

  @override
  String get keywordAligned => 'संरेखित';

  @override
  String get keywordAngular => 'कोणीय';

  @override
  String get keywordOrdinate => 'निर्देशांक';

  @override
  String get keywordContinue => 'जारी रखें';

  @override
  String get keywordBaseline => 'आधार रेखा';

  @override
  String get keywordSelect => 'चुनें';

  @override
  String get keywordXdatum => 'X निर्देशांक';

  @override
  String get keywordYdatum => 'Y निर्देशांक';

  @override
  String get promptDimArc => 'चाप या वृत्त चुनें';

  @override
  String get promptDimAngle =>
      'चाप, वृत्त या रेखा चुनें (शीर्ष देने के लिए Enter)';

  @override
  String get promptDimSecondLine => 'दूसरी रेखा चुनें';

  @override
  String get promptDimVertex => 'कोण का शीर्ष निर्दिष्ट करें';

  @override
  String get promptDimAngleFirst => 'कोण का पहला अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptDimAngleSecond => 'कोण का दूसरा अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptDimArcLocation => 'डाइमेंशन चाप का स्थान निर्दिष्ट करें';

  @override
  String get promptDimFeature => 'मापने का बिंदु निर्दिष्ट करें';

  @override
  String get promptDimLeaderEnd => 'लीडर का अंतिम बिंदु निर्दिष्ट करें';

  @override
  String get promptDimSelect =>
      'जिस डाइमेंशन से आगे बढ़ना है उसे उपयोग वाले सिरे के पास चुनें';

  @override
  String get noteDimArc => 'कोई चाप या वृत्त चुनें।';

  @override
  String get noteDimAngle => 'कोई चाप, वृत्त या रेखा चुनें।';

  @override
  String get noteDimLine => 'कोई रेखा चुनें।';

  @override
  String get noteDimParallel =>
      'ये रेखाएँ समानांतर हैं, इसलिए इनके बीच कोई कोण नहीं है।';

  @override
  String get noteDimNone => 'आगे बढ़ने के लिए अभी कोई डाइमेंशन नहीं है।';

  @override
  String get noteDimContinue =>
      'त्रिज्या और व्यास के डाइमेंशन जारी नहीं रखे जा सकते।';

  @override
  String get commandPedit => 'पॉलीलाइन संपादित करें';

  @override
  String get helpPedit => 'पॉलीलाइन संपादित करें: जोड़ना, चौड़ाई, शीर्ष, वक्र';

  @override
  String get keywordOpen => 'खोलें';

  @override
  String get keywordDecurve => 'सीधा करें';

  @override
  String get keywordReverse => 'उलटें';

  @override
  String get keywordAddVertex => 'शीर्ष जोड़ें';

  @override
  String get keywordRemoveVertex => 'शीर्ष हटाएँ';

  @override
  String get keywordMultiple => 'एकाधिक';

  @override
  String get promptPedit => 'एक पॉलीलाइन, रेखा या चाप चुनें';

  @override
  String get promptPeditOption =>
      'क्या बदलना है चुनें (समाप्त करने के लिए Enter)';

  @override
  String get promptPeditWidth => 'सभी खंडों के लिए नई चौड़ाई निर्दिष्ट करें';

  @override
  String get promptAddVertex =>
      'जहाँ शीर्ष जोड़ना है वहाँ पॉलीलाइन पर क्लिक करें (पूरा होने पर Enter)';

  @override
  String get promptPlaceVertex => 'नए शीर्ष का स्थान निर्दिष्ट करें';

  @override
  String get promptRemoveVertex =>
      'हटाने के लिए शीर्ष पर क्लिक करें (पूरा होने पर Enter)';

  @override
  String get notePeditUnsupported =>
      'केवल पॉलीलाइन, रेखाएँ और चाप इस तरह संपादित हो सकते हैं';

  @override
  String get notePeditNoCurve => 'वक्र के लिए कम से कम तीन बिंदु चाहिए';

  @override
  String get noteVertexNeeded => 'पॉलीलाइन को बचे हुए शीर्ष चाहिए';

  @override
  String get osnapTangent => 'स्पर्शरेखा';

  @override
  String get osnapNone => 'कोई नहीं';

  @override
  String noteNoSnap(String snap) {
    return 'यहाँ नहीं मिला: $snap';
  }

  @override
  String get noteHeightIgnored => 'Z मान को अनदेखा किया गया';

  @override
  String get helpMspace => 'लेआउट के व्यूपोर्ट में मॉडल पर काम करें';

  @override
  String get helpPspace => 'व्यूपोर्ट से लेआउट पर वापस जाएँ';

  @override
  String get noteNoViewport =>
      'इस लेआउट में काम करने के लिए कोई व्यूपोर्ट नहीं है। MVIEW से एक बनाएँ।';

  @override
  String get freezeInViewport => 'इस व्यूपोर्ट में फ़्रीज़ करें';

  @override
  String get thawInViewport => 'इस व्यूपोर्ट में अनफ़्रीज़ करें';

  @override
  String get keywordStyle => 'शैली';

  @override
  String get newLayout => 'नया लेआउट';

  @override
  String get copyLayout => 'लेआउट कॉपी करें';

  @override
  String get renameLayout => 'लेआउट का नाम बदलें';

  @override
  String get deleteLayout => 'लेआउट हटाएँ';

  @override
  String get pageSetup => 'पेज सेटअप';

  @override
  String get layoutMenu => 'लेआउट विकल्प';

  @override
  String get layoutNameTaken => 'इस नाम का लेआउट मौजूद है';

  @override
  String get layoutNameInvalid =>
      'नाम 255 वर्णों से लंबा नहीं हो सकता और इसमें ये वर्ण नहीं हो सकते: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'संशोधन बादल';

  @override
  String get commandOverkill => 'डुप्लिकेट हटाएँ';

  @override
  String get commandPurge => 'सफ़ाई';

  @override
  String get helpCloud => 'बदलाव के चारों ओर संशोधन बादल';

  @override
  String get helpOverkill => 'डुप्लिकेट और एक-दूसरे पर चढ़े ऑब्जेक्ट हटाएँ';

  @override
  String get helpPurge =>
      'जिन ब्लॉक, लेयर और शैलियों का उपयोग नहीं है उन्हें हटाएँ';

  @override
  String get keywordArcLength => 'चाप की लंबाई';

  @override
  String get keywordRectangular => 'आयताकार';

  @override
  String get keywordPolygonal => 'बहुभुज';

  @override
  String get keywordBlocks => 'ब्लॉक';

  @override
  String get keywordLayers => 'लेयर';

  @override
  String get keywordLinetypes => 'रेखा प्रकार';

  @override
  String get keywordTextStyles => 'टेक्स्ट शैलियाँ';

  @override
  String get keywordDimStyles => 'आयाम शैलियाँ';

  @override
  String promptCloudArc(String length) {
    return 'चाप की लंबाई निर्दिष्ट करें <$length>';
  }

  @override
  String get promptCloudObject => 'जिस ऑब्जेक्ट को बादल बनाना है उसे चुनें';

  @override
  String get promptPurge => 'क्या हटाना है चुनें (समाप्त करने के लिए Enter)';

  @override
  String get noteCloudUnsupported => 'उस ऑब्जेक्ट को बादल नहीं बनाया जा सकता';

  @override
  String get noteNoDuplicates =>
      'कोई डुप्लिकेट या एक-दूसरे पर चढ़ा ऑब्जेक्ट नहीं मिला';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'हटाए गए डुप्लिकेट: $duplicatesString, दूसरों में जोड़े गए: $joinedString';
  }

  @override
  String get noteNothingUnused => 'हटाने के लिए कुछ भी अप्रयुक्त नहीं है';

  @override
  String noteUnused(String list) {
    return 'अप्रयुक्त: $list';
  }

  @override
  String notePurged(String list) {
    return 'हटाए गए: $list';
  }

  @override
  String get promptBlocksAlong => 'ब्लॉक को ऑब्जेक्ट के अनुसार घुमाएँ? <हाँ>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'जोड़े गए ब्लॉक: $countString';
  }

  @override
  String get commandClipViewport => 'व्यूपोर्ट काटें';

  @override
  String get helpVpclip => 'व्यूपोर्ट को दूसरे आकार में काटें';

  @override
  String get promptViewport => 'एक व्यूपोर्ट चुनें';

  @override
  String get promptViewportShape =>
      'व्यूपोर्ट के किनारे के लिए एक बंद ऑब्जेक्ट चुनें';

  @override
  String get noteViewportShape =>
      'व्यूपोर्ट को शीट पर समतल पड़ी बंद पॉलीलाइन, वृत्त, दीर्घवृत्त या बंद स्प्लाइन के आकार में काटा जा सकता है।';

  @override
  String get keywordDelete => 'हटाएँ';

  @override
  String get promptLeaderStart => 'तीर किस ओर इशारा करे, निर्दिष्ट करें';

  @override
  String get promptLeaderNext =>
      'अगला बिंदु निर्दिष्ट करें (नोट लिखने के लिए Enter)';

  @override
  String get promptLeaderText => 'नोट दर्ज करें (कोई नहीं के लिए Enter)';

  @override
  String get helpLeader => 'नोट के साथ तीर';

  @override
  String get promptPolyline2d => 'एक 2D पॉलीलाइन चुनें';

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

    return 'बदले गए कोने: $doneString, जैसे थे वैसे छोड़े गए: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER रेखाओं पर और एक ही 2D पॉलीलाइन के दो खंडों पर काम करता है।';

  @override
  String get keywordArea => 'क्षेत्रफल';

  @override
  String get keywordDimensions => 'आयाम';

  @override
  String promptLineWidth(String width) {
    return 'रेखा की चौड़ाई निर्दिष्ट करें <$width>';
  }

  @override
  String get promptRectArea => 'आयत का क्षेत्रफल दर्ज करें';

  @override
  String get promptRectWidth => 'आयत की चौड़ाई निर्दिष्ट करें';

  @override
  String get promptRectHeight => 'आयत की ऊँचाई निर्दिष्ट करें';

  @override
  String get promptRectSide => 'कोने की उस ओर क्लिक करें जहाँ आयत बनाना है';

  @override
  String get keywordTwoTangents => '2 स्पर्श, त्रिज्या';

  @override
  String get keywordThreeTangents => '3 स्पर्श';

  @override
  String get promptTangentFirst => 'पहला ऑब्जेक्ट चुनें जिसे वृत्त स्पर्श करे';

  @override
  String get promptTangentSecond =>
      'दूसरा ऑब्जेक्ट चुनें जिसे वृत्त स्पर्श करे';

  @override
  String get promptTangentThird => 'तीसरा ऑब्जेक्ट चुनें जिसे वृत्त स्पर्श करे';

  @override
  String promptTangentRadius(String radius) {
    return 'वृत्त की त्रिज्या निर्दिष्ट करें <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'वृत्त रेखाओं, चापों, वृत्तों और 2D पॉलीलाइनों को स्पर्श कर सकता है।';

  @override
  String get noteNoTangentCircle =>
      'ऐसा कोई वृत्त इन ऑब्जेक्ट को स्पर्श नहीं करता।';

  @override
  String get commandExtrude => 'एक्सट्रूड';

  @override
  String get commandRevolve => 'परिक्रमण';

  @override
  String get commandSweep => 'स्वीप';

  @override
  String get commandLoft => 'लॉफ़्ट';

  @override
  String get helpExtrude => 'रूपरेखा को ऊपर उठाकर ठोस बनाएँ';

  @override
  String get helpRevolve => 'रूपरेखा को अक्ष के चारों ओर घुमाकर ठोस बनाएँ';

  @override
  String get helpSweep => 'रूपरेखा को पथ के साथ ले जाकर ठोस बनाएँ';

  @override
  String get helpLoft => 'एक-दूसरे के ऊपर की रूपरेखाओं के बीच ठोस बनाएँ';

  @override
  String get keywordTaper => 'टेपर';

  @override
  String promptExtrudeHeight(String height) {
    return 'एक्सट्रूज़न की ऊँचाई निर्दिष्ट करें <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'टेपर का कोण निर्दिष्ट करें <$angle>';
  }

  @override
  String get promptAxisStart => 'अक्ष की शुरुआत निर्दिष्ट करें';

  @override
  String get promptAxisEnd => 'अक्ष का अंत निर्दिष्ट करें';

  @override
  String get promptAxisObject => 'अक्ष के रूप में एक रेखा चुनें';

  @override
  String promptRevolveAngle(String angle) {
    return 'परिक्रमण कोण निर्दिष्ट करें <$angle>';
  }

  @override
  String get promptSweepPath => 'स्वीप का पथ चुनें';

  @override
  String get notePathUnsupported =>
      'पथ रेखा, वक्र, हेलिक्स या 2D पॉलीलाइन हो सकता है। 3D पॉलीलाइन और तिरछी रेखाएँ अभी काम नहीं करतीं।';

  @override
  String get promptLoftSection =>
      'नीचे से ऊपर की ओर बंद रूपरेखाएँ चुनें (पूरा होने पर Enter)';

  @override
  String get promptLoftTip => 'वह बिंदु निर्दिष्ट करें जहाँ ठोस समाप्त होता है';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'पिछली रूपरेखा से ऊपर रूपरेखा $number की ऊँचाई निर्दिष्ट करें <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'एक बंद रूपरेखा चाहिए: वृत्त, बंद पॉलीलाइन, या आपस में मिलती रेखाएँ और चाप।';

  @override
  String noteSolidFailed(String reason) {
    return 'ठोस नहीं बनाया जा सकता: $reason';
  }

  @override
  String get commandUnion => 'संघ';

  @override
  String get commandSubtract => 'घटाव';

  @override
  String get commandIntersect => 'प्रतिच्छेदन';

  @override
  String get helpUnion => 'ठोसों को जोड़कर एक बनाएँ';

  @override
  String get helpSubtract => 'ठोसों को दूसरे ठोसों से काटकर हटाएँ';

  @override
  String get helpIntersect => 'केवल ठोसों का साझा भाग रखें';

  @override
  String get promptSolidsToCombine =>
      'जोड़ने के लिए ठोस चुनें (पूरा होने पर Enter)';

  @override
  String get promptSolidsToCutAway =>
      'काटकर हटाने वाले ठोस चुनें (पूरा होने पर Enter)';

  @override
  String get noteNeedsSolids => 'पर्याप्त ठोस नहीं चुने गए।';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'छोड़े गए: $countString। शीट मेटल, दर्पण किए या खींचे गए पुर्ज़े और अन्य ऑब्जेक्ट जोड़े नहीं जा सकते।';
  }

  @override
  String get noteSeenFromEdge =>
      'दृश्य को थोड़ा घुमाएँ: आरेखण तल किनारे से दिख रहा है';

  @override
  String get showAllLayers => 'सभी लेयर दिखाएँ';

  @override
  String get hideAllLayers => 'सभी लेयर छिपाएँ';

  @override
  String get promptPartsToCutFrom =>
      'जिनसे काटना है वे सॉलिड या एक शीट मेटल पार्ट चुनें (पूरा होने पर Enter)';

  @override
  String get noteSheetAlone =>
      'शीट मेटल एक बार में एक ही पार्ट काटा जाता है। बाकी पार्ट छोड़ दिए गए।';

  @override
  String get commandScanAlign => 'स्कैन सीध में लाएँ';

  @override
  String get helpScanAlign => '3D स्कैन को समतल, चौकोर और शून्य पर रखें';

  @override
  String get promptScanLevel =>
      'समतल करने के लिए फ़र्श या कोई और सतह क्लिक करें, या छोड़ने के लिए Enter दबाएँ';

  @override
  String get promptScanSquare =>
      'X और Y की सीध में लाने के लिए दीवार या किनारा क्लिक करें, या छोड़ने के लिए Enter दबाएँ';

  @override
  String get promptScanZero =>
      'X 0, Y 0 पर रखने के लिए बिंदु क्लिक करें, या समाप्त करने के लिए Enter दबाएँ';

  @override
  String get promptScanLooking => 'फ़र्श और दीवारें खोजी जा रही हैं…';

  @override
  String get keywordAutomatic => 'स्वचालित';

  @override
  String get noteNeedsScan => '3D दृश्य में किसी 3D स्कैन पर क्लिक करें';

  @override
  String get noteScanNotFlat => 'वहाँ कोई सपाट सतह नहीं मिली';

  @override
  String get noteScanNotUpright =>
      'यह क्षैतिज है। किसी खड़ी चीज़ पर क्लिक करें।';

  @override
  String measureGap(String length) {
    return 'सतहों के बीच $length';
  }

  @override
  String get helpMove3d =>
      'ऑब्जेक्ट को किसी भी दिशा में ले जाएँ, ऊपर और नीचे भी';

  @override
  String get helpRotate3d =>
      'ऑब्जेक्ट को किसी बिंदु से गुज़रने वाले अक्ष के चारों ओर घुमाएँ';

  @override
  String get helpRotateAxis =>
      'ऑब्जेक्ट को अंतरिक्ष में किसी भी रेखा के चारों ओर घुमाएँ';

  @override
  String get helpScale3d =>
      'ऑब्जेक्ट को अंतरिक्ष में किसी बिंदु के सापेक्ष स्केल करें';

  @override
  String get helpMirror3d => 'ऑब्जेक्ट को किसी भी तल में मिरर करें';

  @override
  String get helpArray3d =>
      'ऑब्जेक्ट को पंक्तियों, स्तंभों और स्तरों में, या किसी अक्ष के चारों ओर कॉपी करें';

  @override
  String get promptAxisThrough => 'अक्ष पर एक बिंदु निर्दिष्ट करें';

  @override
  String get promptAxisCurve => 'रेखा, वृत्त या चाप चुनें';

  @override
  String get promptAxisDirection => 'अक्ष की दिशा निर्दिष्ट करें';

  @override
  String get promptAngleOrStart => 'घूर्णन कोण या आरंभ बिंदु निर्दिष्ट करें';

  @override
  String get promptPlaneFirst => 'मिरर तल पर पहला बिंदु निर्दिष्ट करें';

  @override
  String get promptPlaneSecond => 'मिरर तल पर दूसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptPlaneThird => 'मिरर तल पर तीसरा बिंदु निर्दिष्ट करें';

  @override
  String get promptPlaneThrough => 'तल पर एक बिंदु निर्दिष्ट करें';

  @override
  String get promptPlaneFacing => 'वह बिंदु निर्दिष्ट करें जिसकी ओर तल है';

  @override
  String get promptPlaneObject => 'वृत्त, चाप, समतल पॉलीलाइन या फलक चुनें';

  @override
  String get promptArrayType => 'ऐरे का प्रकार निर्दिष्ट करें';

  @override
  String get promptArrayLevels => 'स्तरों की संख्या दर्ज करें <1>';

  @override
  String get promptArrayLevelGap => 'स्तरों के बीच की दूरी निर्दिष्ट करें';

  @override
  String get promptArrayTurn => 'प्रतियाँ भी घुमाएँ?';

  @override
  String get noteNoAxis => 'उसका कोई अक्ष नहीं है';

  @override
  String get noteNoPlane => 'वह समतल नहीं है';

  @override
  String get keywordXaxis => 'X अक्ष';

  @override
  String get keywordYaxis => 'Y अक्ष';

  @override
  String get keywordZaxis => 'Z अक्ष';

  @override
  String get keywordFree => 'मुक्त';

  @override
  String get keywordView => 'दृश्य';

  @override
  String get keywordPolar => 'ध्रुवीय';

  @override
  String get commandScanSlice => 'स्कैन काटें';

  @override
  String get helpScanSlice => '3D स्कैन को रेखाओं, चापों और वृत्तों में काटें';

  @override
  String get promptScanSlice =>
      'जिस ऊँचाई पर काटना है वहाँ स्कैन क्लिक करें, या ऊँचाई टाइप करें';

  @override
  String get promptScanSliceFrom => 'वह बिंदु क्लिक करें जिससे खड़ा कट गुज़रे';

  @override
  String get promptScanSliceTo => 'खड़े कट के लिए दूसरा बिंदु क्लिक करें';

  @override
  String get promptScanThickness =>
      'बिंदुओं की परत की मोटाई टाइप करें, या स्वचालित के लिए Enter दबाएँ';

  @override
  String get promptScanCutting => 'रेखाएँ और चाप खोजे जा रहे हैं…';

  @override
  String get keywordUpright => 'खड़ा';

  @override
  String get keywordLevel => 'समतल';

  @override
  String get keywordThickness => 'मोटाई';

  @override
  String get noteScanNothingCut =>
      'वहाँ कोई रेखा नहीं मिली। कोई और ऊँचाई या जगह आज़माएँ।';

  @override
  String noteScanCut(int count) {
    return 'लेयर Scan slice पर $count रूपरेखाएँ बनाई गईं';
  }

  @override
  String get noteSheetMetalSize =>
      'शीट मेटल पार्ट स्केल नहीं होते: इसके बजाय उनके माप बदलें';

  @override
  String get noteDimUnsure =>
      'इस दृश्य से इन बिंदुओं के बीच का असली माप पता नहीं चल सकता, इसलिए आयाम लाल प्रश्नचिह्न दिखाता है। पुर्ज़े के किनारों पर बिंदु चुनें, या ऐसा दृश्य जो उसे सीधे सामने से दिखाए।';

  @override
  String get noteDimAtAngle =>
      'यह दृश्य तिरछा है, इसलिए माप शीट का है। सही माप के लिए दोनों बिंदु मॉडल के किनारों पर चुनें।';

  @override
  String get commandHelix => 'हेलिक्स';

  @override
  String get helpHelix =>
      'हेलिक्स बनाएँ, जिसके साथ स्प्रिंग या चूड़ी स्वीप की जा सके';

  @override
  String promptHelixTopRadius(String radius) {
    return 'ऊपरी त्रिज्या बताएँ <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'ऊपरी व्यास बताएँ <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'हेलिक्स की ऊँचाई बताएँ <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'फेरों की संख्या बताएँ <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'हर फेरे की ऊँचाई बताएँ <$pitch>';
  }

  @override
  String get noteHelixTurns => 'हेलिक्स में 500 तक फेरे हो सकते हैं।';

  @override
  String get keywordTurns => 'फेरे';

  @override
  String get keywordPitch => 'पिच';

  @override
  String get keywordLeftHand => 'बायाँ';

  @override
  String get keywordRightHand => 'दायाँ';

  @override
  String get noteFitsRefuse =>
      'बैठाई गई जगहें इसकी अनुमति नहीं देतीं, कुछ नहीं हिलाया गया';

  @override
  String get noteFitsShort =>
      'बैठाई गई जगहों ने उसे वहाँ तक पूरा नहीं जाने दिया';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'साथ में हिले बैठाए गए पार्ट: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'जिन पार्ट की बैठाई गई जगहें हट गईं: $countString';
  }

  @override
  String get commandViewportSettings => 'व्यूपोर्ट सेटिंग';

  @override
  String get helpVpset => 'व्यूपोर्ट का नाम, स्केल, दृश्य और लॉक';

  @override
  String get promptViewportSetting => 'क्या बदलना है';

  @override
  String get promptViewportName => 'व्यूपोर्ट का नाम';

  @override
  String get promptViewportScale => 'स्केल, जैसे 1:50';

  @override
  String get promptViewportView => 'कहाँ से देखना है';

  @override
  String get noteViewportLocked =>
      'व्यूपोर्ट लॉक है। स्केल या दृश्य बदलने के लिए इसे अनलॉक करें।';

  @override
  String get keywordOn => 'चालू';

  @override
  String get keywordUnlock => 'अनलॉक करें';

  @override
  String get viewCurrent => 'मौजूदा 3D दृश्य';

  @override
  String get viewTop => 'शीर्ष';

  @override
  String get viewBottom => 'नीचे';

  @override
  String get viewFront => 'सामने';

  @override
  String get viewBack => 'पीछे';

  @override
  String get viewLeft => 'बाएँ';

  @override
  String get viewRight => 'दायाँ';

  @override
  String get viewSouthwest => 'दक्षिण-पश्चिम आइसोमेट्रिक';

  @override
  String get viewSoutheast => 'दक्षिण-पूर्व आइसोमेट्रिक';

  @override
  String get viewNortheast => 'उत्तर-पूर्व आइसोमेट्रिक';

  @override
  String get viewNorthwest => 'उत्तर-पश्चिम आइसोमेट्रिक';

  @override
  String get commandViewBase => '2D दृश्य';

  @override
  String get commandViewProj => 'प्रक्षेपित दृश्य';

  @override
  String get commandFlatshot => 'समतल रेखाएँ';

  @override
  String get helpViewBase => '3D पुर्ज़ों को एक ओर से बनाएँ, फिर बगल की ओर से';

  @override
  String get helpViewProj => '2D दृश्य के बगल की ओर बनाएँ';

  @override
  String get helpFlatshot =>
      '3D पुर्ज़े जैसे अभी दिखते हैं, सादी रेखाओं में बनाएँ';

  @override
  String get promptSelectParts =>
      '3D पुर्ज़े चुनें, या पूरे मॉडल के लिए Enter दबाएँ';

  @override
  String get promptViewSide => 'देखने की दिशा चुनें';

  @override
  String promptViewScale(String scale) {
    return 'दृश्य का स्केल बताएँ, जैसे 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'एक 2D दृश्य चुनें';

  @override
  String get promptViewPosition => 'दृश्य की स्थिति बताएँ';

  @override
  String get promptProjectedView =>
      'प्रक्षेपित दृश्य की स्थिति बताएँ, या समाप्त करने के लिए Enter दबाएँ';

  @override
  String get noteNoParts => 'बनाने के लिए कोई 3D पुर्ज़ा नहीं है';

  @override
  String get noteHiddenLinesOn => 'छिपी रेखाएँ दिखेंगी';

  @override
  String get noteHiddenLinesOff => 'छिपी रेखाएँ नहीं दिखेंगी';

  @override
  String get noteTangentLinesOn => 'स्पर्श रेखाएँ दिखेंगी';

  @override
  String get noteTangentLinesOff => 'स्पर्श रेखाएँ नहीं दिखेंगी';

  @override
  String noteNotAScale(String text) {
    return '$text स्केल नहीं है';
  }

  @override
  String get keywordOrientation => 'दिशा';

  @override
  String get keywordHidden => 'छिपी रेखाएँ';

  @override
  String get keywordTangent => 'स्पर्श रेखाएँ';

  @override
  String get keywordThirdAngle => 'तृतीय कोण';

  @override
  String get keywordFirstAngle => 'प्रथम कोण';

  @override
  String get keywordSwIso => 'दक्षिण-पश्चिम आइसोमेट्रिक';

  @override
  String get keywordSeIso => 'दक्षिण-पूर्व आइसोमेट्रिक';

  @override
  String get keywordNeIso => 'उत्तर-पूर्व आइसोमेट्रिक';

  @override
  String get keywordNwIso => 'उत्तर-पश्चिम आइसोमेट्रिक';

  @override
  String get promptExtrudeFrom =>
      'एक बिंदु बताएँ, फिर दूसरा सिरा बगल में कितना खिसकता है';

  @override
  String get promptExtrudeTo => 'बताएँ कि उस बिंदु से दूसरा सिरा कहाँ जाता है';

  @override
  String get promptExtrudePath => 'अनुसरण के लिए तिरछी रेखा या वक्र चुनें';

  @override
  String get keywordPath => 'पथ';

  @override
  String get keywordSmooth => 'चिकना';

  @override
  String get keywordStraight => 'सीधा';

  @override
  String get keywordNormal => 'लंबवत सिरे';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'लेआउट के $count आयाम अब मॉडल से मेल नहीं खाते। वे लाल रंग में चिह्नित हैं: उनके सिरों को सही जगह पर खींचें।',
      one:
          'लेआउट का $count आयाम अब मॉडल से मेल नहीं खाता। वह लाल रंग में चिह्नित है: उसके सिरों को सही जगह पर खींचें।',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'काट दृश्य';

  @override
  String get helpViewSection => '2D दृश्य पर बनी रेखा से पुर्ज़ों को काटें';

  @override
  String get promptSectionStart => 'काट रेखा का आरंभ बताएँ';

  @override
  String get promptSectionNext => 'काट रेखा का अगला बिंदु बताएँ';

  @override
  String get promptSectionMiddle =>
      'बताएँ कि काट पुर्ज़ों के बीच में कहाँ रुके';

  @override
  String get promptSectionPosition => 'काट दृश्य की स्थिति बताएँ';

  @override
  String get keywordFullSection => 'पूर्ण काट';

  @override
  String get keywordHalfSection => 'अर्ध काट';

  @override
  String get keywordSteppedSection => 'सीढ़ीदार काट';

  @override
  String get commandScanFit => 'पार्ट को स्कैन से मिलाएँ';

  @override
  String get helpScanFit =>
      'संपादन योग्य शीट मेटल पार्ट को उसके 3D स्कैन से मिलाएँ';

  @override
  String get commandScanCompare => 'स्कैन की पार्ट से तुलना करें';

  @override
  String get helpScanCompare =>
      'रंगों से दिखाएँ कि 3D स्कैन पार्ट से कितना दूर है';

  @override
  String get keywordRound => 'पूर्णांकित';

  @override
  String get keywordOtherside => 'दूसरी ओर';

  @override
  String promptScanFit(String size) {
    return 'स्कैन से शीट मेटल पार्ट मिलाने के लिए Enter दबाएँ, माप $size तक पूर्णांकित होंगे';
  }

  @override
  String promptScanFitPick(String size) {
    return 'जिस स्कैन से शीट मेटल पार्ट मिलाना है उस पर क्लिक करें, माप $size तक पूर्णांकित होंगे';
  }

  @override
  String get promptScanFitRound =>
      'लिखें कि माप किस तक पूर्णांकित हों, या मापे अनुसार रखने के लिए 0';

  @override
  String get promptScanFitThickness =>
      'शीट की मोटाई लिखें, या मापने के लिए Enter दबाएँ';

  @override
  String get promptScanFitting => 'समतल सतहें, मोड़ और छेद खोजे जा रहे हैं…';

  @override
  String get promptScanComparing => 'स्कैन से पार्ट तक की दूरी मापी जा रही है…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'शीट मेटल $thickness मोटी (मापी गई $measured), मोड़: $bends, छेद: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'शीट मेटल $thickness मोटी, मोड़: $bends, छेद: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'स्कैन का आधा भाग पार्ट से $half के भीतर है, 95% $most के भीतर';
  }

  @override
  String get noteScanUnproven =>
      'असली स्कैन पर अभी सिद्ध नहीं हुआ है। कुछ बनाने से पहले असली पार्ट पर माप जाँचें।';

  @override
  String get noteScanSideUnknown =>
      'स्कैन नहीं दिखाता कि सामग्री किस ओर है। गलत हो तो पूर्ववत करें और “दूसरी ओर” का उपयोग करें।';

  @override
  String get noteScanOtherSideOn => 'सामग्री स्कैन की दूसरी ओर रखी जाएगी';

  @override
  String get noteScanOtherSideOff => 'सामग्री स्कैन की संभावित ओर रखी जाएगी';

  @override
  String noteScanLeftOut(int count) {
    return 'जोड़ने वाला मोड़ न मिलने से छोड़े गए समतल टुकड़े: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'स्कैन में भरी गई खाली जगहें: $count। जाँचें कि कोई छेद न हो।';
  }

  @override
  String get noteScanFewEdges =>
      'शीट के किनारे स्कैन में लगभग नहीं हैं, इसलिए उसकी रूपरेखा कम निश्चित है';

  @override
  String get noteScanOneSide =>
      'स्कैन में शीट की केवल एक ओर है, इसलिए उसकी मोटाई नहीं मापी जा सकती';

  @override
  String get noteScanNoSheet => 'स्कैन में कोई समतल शीट नहीं मिली';

  @override
  String get noteScanNoFit => 'कोई शीट मेटल पार्ट स्कैन से मेल नहीं खाता';

  @override
  String get noteScanNoPart => 'स्कैन के पास कोई पार्ट नहीं है';

  @override
  String get scanLegendInside => 'अंदर';

  @override
  String get scanLegendOutside => 'बाहर';

  @override
  String get scanLegendFar => 'धूसर किसी पार्ट के पास नहीं है';

  @override
  String get commandViewEdit => 'दृश्य संपादित करें';

  @override
  String get helpViewEdit => '2D दृश्यों की रेखाएँ और स्केल बदलें';

  @override
  String get promptSelectViews => '2D दृश्य चुनें';

  @override
  String get promptEditView =>
      'चुनें कि क्या बदलना है, या समाप्त करने के लिए Enter दबाएँ';

  @override
  String get noteNoViews => 'इनमें 3D पुर्ज़ों का कोई 2D दृश्य नहीं है';

  @override
  String get noteCenterLinesOn => 'केंद्र रेखाएँ दिखेंगी';

  @override
  String get noteCenterLinesOff => 'केंद्र रेखाएँ नहीं दिखेंगी';

  @override
  String get keywordCenterLines => 'केंद्र रेखाएँ';

  @override
  String get commandFourViews => 'चार दृश्य';

  @override
  String get helpVports => 'लेआउट पर मॉडल के सामने, ऊपर, बगल और कोने के दृश्य';

  @override
  String promptFourViews(String projection) {
    return 'चार दृश्यों के लिए पहला कोना ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'मॉडल में दिखाने को कुछ नहीं है, या दृश्यों के लिए जगह नहीं है।';

  @override
  String get commandAlignViewport => 'व्यूपोर्ट संरेखित करें';

  @override
  String get helpVpalign =>
      'एक व्यूपोर्ट में दिखने वाली चीज़ को दूसरे के साथ संरेखित करें';

  @override
  String get promptAlignViewportTo => 'जिस व्यूपोर्ट से संरेखित करना है';

  @override
  String get promptAlignViewport => 'जिस व्यूपोर्ट को संरेखित करना है';

  @override
  String get noteViewportsNotInLine =>
      'इन दोनों दृश्यों में संरेखित करने के लिए कोई साझा दिशा नहीं है।';

  @override
  String get selectLayerObjects => 'इसके ऑब्जेक्ट चुनें';

  @override
  String get zoomToLayer => 'लेयर पर ज़ूम करें';

  @override
  String noteNothingOnLayer(String layer) {
    return 'लेयर $layer पर यहाँ दिखाने या चुनने के लिए कुछ नहीं है।';
  }

  @override
  String get commandLayerCurrent => 'लेयर को वर्तमान बनाएँ';

  @override
  String get commandToCurrentLayer => 'वर्तमान लेयर पर ले जाएँ';

  @override
  String get commandThawLayers => 'सभी लेयर अनफ़्रीज़ करें';

  @override
  String get commandTurnOnLayers => 'सभी लेयर चालू करें';

  @override
  String get promptLayerObject => 'लेयर का कोई ऑब्जेक्ट चुनें';

  @override
  String noteCurrentLayer(String name) {
    return 'वर्तमान लेयर: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'वर्तमान लेयर को फ़्रीज़ नहीं किया जा सकता';

  @override
  String get commandViewportLayers => 'व्यूपोर्ट परतें';

  @override
  String get helpVplayer =>
      'केवल एक व्यूपोर्ट में परतें छिपाएँ या उनका रंग बदलें';

  @override
  String get promptViewportLayers =>
      'परत की किसी वस्तु पर क्लिक करें या परतों के नाम लिखें';

  @override
  String promptViewportLayer(String layers) {
    return 'इस व्यूपोर्ट में $layers';
  }

  @override
  String get promptLayerColor => 'रंग संख्या (1 से 255) या लाल,हरा,नीला';

  @override
  String noteNoSuchLayer(String name) {
    return '$name नाम की कोई परत नहीं है';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name कोई रंग नहीं है';
  }

  @override
  String get keywordReset => 'रीसेट करें';

  @override
  String onlyInViewport(String viewport) {
    return 'केवल $viewport में';
  }

  @override
  String get colorInViewport => 'इस व्यूपोर्ट में रंग';

  @override
  String get colorAsLayer => 'परत के समान';

  @override
  String get undoRenameBlock => 'ब्लॉक का नाम बदलें';

  @override
  String get undoDeleteBlock => 'ब्लॉक हटाएँ';

  @override
  String get selectBlockCopies => 'इसकी प्रतियाँ चुनें';

  @override
  String get zoomToBlockCopies => 'इसकी प्रतियों पर ज़ूम करें';

  @override
  String noteBlockNotHere(String name) {
    return 'ब्लॉक \"$name\" की यहाँ दिखाने या चुनने के लिए कोई प्रति नहीं है।';
  }

  @override
  String get commandViewDetail => 'विस्तृत दृश्य';

  @override
  String get helpViewDetail => '2D दृश्य का एक भाग बड़े स्केल पर बनाएँ';

  @override
  String get promptDetailCenter => 'विवरण का केंद्र बताएँ';

  @override
  String get promptDetailRadius => 'विवरण की त्रिज्या बताएँ';

  @override
  String get promptDetailPosition => 'विस्तृत दृश्य की स्थिति बताएँ';

  @override
  String get commandViewBreak => 'दृश्य तोड़ें';

  @override
  String get helpViewBreak => 'लंबे 2D दृश्य का बीच का भाग छोड़ें';

  @override
  String get promptBreakStart => 'बताएँ कि विराम कहाँ शुरू हो';

  @override
  String get promptBreakEnd => 'बताएँ कि विराम कहाँ समाप्त हो';

  @override
  String get noteBreakTooShort => 'विराम इतना छोटा है कि कुछ नहीं छूटेगा';

  @override
  String get keywordRestoreView => 'पुनर्स्थापित करें';

  @override
  String get commandViewUpdate => 'दृश्य अपडेट करें';

  @override
  String get helpViewUpdate => 'पुर्ज़े बदलने के बाद 2D दृश्य फिर से बनाएँ';

  @override
  String get promptUpdateViews => '2D दृश्य चुनें, या सभी के लिए Enter दबाएँ';

  @override
  String get noteViewsUpdated => 'दृश्य अप टू डेट हैं';

  @override
  String get noteViewsKept =>
      'जो पुर्ज़े अब नहीं हैं, उनके दृश्य वैसे ही छोड़ दिए गए। बाकी अप टू डेट हैं।';

  @override
  String get commandRuledShell => 'रूल्ड शेल';

  @override
  String get helpRuledShell => 'डक्ट की तरह, दो रूपरेखाओं के बीच शीट मोड़ें';

  @override
  String get keywordInside => 'अंदर';

  @override
  String get keywordOutside => 'बाहर';

  @override
  String get promptRuledLower => 'निचली रूपरेखा चुनें, बंद या खुली';

  @override
  String get promptRuledUpper => 'ऊपरी रूपरेखा चुनें';

  @override
  String promptRuledHeight(String distance) {
    return 'निचली रूपरेखा से ऊपरी रूपरेखा की ऊँचाई निर्दिष्ट करें <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'शीट की मोटाई निर्दिष्ट करें <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'अंदरूनी मोड़ त्रिज्या निर्दिष्ट करें <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'कोई वृत्त, चाप या बिना मुक्त वक्र वाली पॉलीलाइन चुनें।';

  @override
  String get noteRuledMixed => 'दोनों रूपरेखाएँ बंद हों, या दोनों खुली।';

  @override
  String get commandXattach => 'ड्रॉइंग जोड़ें';

  @override
  String get commandXref => 'बाहरी संदर्भ';

  @override
  String get helpXref => 'बाहरी संदर्भ को फिर से लोड करें, अलग करें या मिलाएँ';

  @override
  String promptXrefPlace(String name) {
    return '$name का स्थान निर्दिष्ट करें';
  }

  @override
  String get promptXrefName => 'संदर्भ का नाम दर्ज करें';

  @override
  String promptXrefAction(String name) {
    return '$name के साथ क्या करना है?';
  }

  @override
  String get noteNoXrefs => 'यह ड्रॉइंग कोई दूसरी फ़ाइल नहीं दिखाती।';

  @override
  String noteXrefNotRead(String name) {
    return '$name की फ़ाइल पढ़ी नहीं गई है।';
  }

  @override
  String get keywordReload => 'फिर से लोड करें';

  @override
  String get keywordDetach => 'अलग करें';

  @override
  String get keywordBind => 'मिलाएँ';

  @override
  String get noteSheetJoinAlone =>
      'ठोस एक बार में एक ही शीट मेटल पार्ट से जोड़े जाते हैं। बाकी पार्ट छोड़ दिए गए।';

  @override
  String get commandPull => 'धकेलना और खींचना';

  @override
  String get helpPull => 'ठोस के समतल फलक को बाहर खींचें या अंदर धकेलें';

  @override
  String get promptPullFace => 'ठोस का एक समतल फलक चुनें';

  @override
  String get promptPullDistance =>
      'बताएँ कि फलक को कितना बाहर खींचना है, अंदर धकेलने के लिए शून्य से कम';

  @override
  String get notePullFlat => 'केवल ठोस के समतल फलक खींचे जा सकते हैं।';

  @override
  String get notePullSheet =>
      'शीट मेटल पार्ट के फलक नहीं खींचे जा सकते। इसके बजाय उनके फ्लैंज की लंबाई बदलें।';

  @override
  String get notePullLinked => 'यह पार्ट दूसरी फ़ाइल का है। इसे वहीं बदलें।';

  @override
  String get notePullNone => 'उस बिंदु पर कोई ठोस नहीं है।';

  @override
  String get commandCutView => 'काटकर देखें';

  @override
  String get helpCutView => 'अंदर देखने के लिए 3D दृश्य को एक तल से काटें';

  @override
  String get promptCutFace =>
      'किसी फलक के साथ काटने के लिए उस पर क्लिक करें, या बीच से काटने के लिए छेद के अंदर';

  @override
  String get promptCutAt => 'कहाँ काटना है, क्लिक करें या लिखें';

  @override
  String get noteCutNothing => '3D में काटने के लिए कुछ नहीं है।';

  @override
  String get keywordFlip => 'पलटें';

  @override
  String get commandShell => 'खोखला करें';

  @override
  String get helpShell => 'कुछ फलक खुले छोड़कर ठोस को खोखला करें';

  @override
  String get promptShellFaces =>
      'ठोस के जो फलक खुले छोड़ने हैं उन पर क्लिक करें';

  @override
  String promptShellWall(String thickness) {
    return 'और खुले फलकों पर क्लिक करें, या दीवारों की मोटाई लिखें, बाहर की दीवारों के लिए शून्य से कम <$thickness>';
  }

  @override
  String get noteShellOther => 'सभी फलक एक ही ठोस पर होने चाहिए।';

  @override
  String get noteShellSheet => 'शीट मेटल के पुर्ज़े खोखले नहीं किए जा सकते।';

  @override
  String get keywordClosed => 'बंद';

  @override
  String get commandMaterial => 'सामग्री';

  @override
  String get helpMaterial =>
      'बताएँ कि पुर्ज़े किससे बने हैं, रूप और वज़न के लिए';

  @override
  String get promptMaterialParts => 'पुर्ज़े चुनें';

  @override
  String promptMaterialNow(String material) {
    return 'सामग्री चुनें, अभी $material';
  }

  @override
  String get promptMaterial => 'सामग्री चुनें';

  @override
  String get promptMaterialName => 'सामग्री का नाम लिखें';

  @override
  String promptMaterialDensity(String density) {
    return 'घनत्व g/cm³ में लिखें <$density>';
  }

  @override
  String get promptMaterialFinish => 'सतह की चमक चुनें';

  @override
  String get noteMaterialNone =>
      'इनमें से कोई ऐसा पुर्ज़ा नहीं है जिसे सामग्री दी जा सके।';

  @override
  String get noteMaterialDensity => 'घनत्व शून्य से अधिक होना चाहिए।';

  @override
  String noteMaterialMass(String mass) {
    return 'वज़न: $mass kg';
  }

  @override
  String get keywordOther => 'अन्य';

  @override
  String get keywordNone => 'कोई नहीं';

  @override
  String get keywordFinish => 'सतह';

  @override
  String get materialSteel => 'इस्पात';

  @override
  String get materialStainless => 'स्टेनलेस स्टील';

  @override
  String get materialGalvanized => 'गैल्वनाइज़्ड इस्पात';

  @override
  String get materialPainted => 'पेंट किया इस्पात';

  @override
  String get materialAluminum => 'एल्युमिनियम';

  @override
  String get materialBrass => 'पीतल';

  @override
  String get materialCopper => 'ताँबा';

  @override
  String get materialPlastic => 'प्लास्टिक';

  @override
  String get materialRubber => 'रबर';

  @override
  String get materialWood => 'लकड़ी';

  @override
  String get finishPlain => 'सादा';

  @override
  String get finishMatte => 'मैट';

  @override
  String get finishGlossy => 'चमकदार';

  @override
  String get finishBrushed => 'ब्रश किया हुआ';

  @override
  String get finishPolished => 'पॉलिश किया हुआ';

  @override
  String get commandLight => 'रोशनी';

  @override
  String get helpLight => 'चुनें कि 3D दृश्य में रोशनी कहाँ से आए';

  @override
  String get promptLight => 'क्लिक करें कि रोशनी कहाँ से आए';

  @override
  String promptLightSide(String angle) {
    return 'लिखें कि वह दाईं ओर से कितने अंश पर आए, बाईं ओर के लिए शून्य से कम <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'प्लान में उसकी दिशा लिखें, X से अंशों में <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'लिखें कि वह ऊपर से कितने अंश पर आए <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'चमक प्रतिशत में लिखें <$percent>';
  }

  @override
  String get noteLightNoView => 'पहले ड्रॉइंग को 3D में घुमाएँ।';

  @override
  String get noteLightBrightness => 'चमक 20 से 300 प्रतिशत के बीच होनी चाहिए।';

  @override
  String get keywordBrightness => 'चमक';

  @override
  String get keywordViewer => 'दर्शक';

  @override
  String get keywordModel => 'मॉडल';
}
