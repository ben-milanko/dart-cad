// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline =>
      'DWG, DXF ve DGN çizimlerini görüntüleyin ve düzenleyin';

  @override
  String get openDrawing => 'Çizim aç';

  @override
  String get newDrawing => 'Yeni çizim';

  @override
  String get sampleModel => 'Örnek model';

  @override
  String dropHint(String shortcut) {
    return 'veya bir dosyayı buraya bırakın · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 ve V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Son kullanılanlar';

  @override
  String get clearRecent => 'Temizle';

  @override
  String get removeFromList => 'Listeden kaldır';

  @override
  String get cancel => 'İptal';

  @override
  String get ok => 'Tamam';

  @override
  String get close => 'Kapat';

  @override
  String get discardTitle => 'Değişiklikler atılsın mı?';

  @override
  String discardBody(String name) {
    return '$name dosyasında kaydedilmemiş değişiklikler var.';
  }

  @override
  String get discard => 'At';

  @override
  String overwriteTitle(String name) {
    return '$name üzerine yazılsın mı?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Dosyadan kaldırılacak: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Basitleştirilerek kaydedilecek: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Bu dosyanın bazı bölümleri okunamadı ve kaybolacak.';

  @override
  String dgnUnsaved(String items) {
    return 'DGN olarak kaydedilemeyen değişiklikler: $items';
  }

  @override
  String get dgnCheckFile =>
      'DGN olarak kaydetme yeni bir özelliktir. Kaydedilen dosyaya güvenmeden önce onu MicroStation\'da kontrol edin.';

  @override
  String get saveCopy => 'Kopyasını kaydet…';

  @override
  String get overwrite => 'Üzerine yaz';

  @override
  String get untitled => 'Adsız';

  @override
  String get drawing => 'Çizim';

  @override
  String get dxfFileType => 'DXF çizimi';

  @override
  String get dgnFileType => 'DGN çizimi';

  @override
  String get drawingsFileType => 'Çizimler';

  @override
  String couldNotSave(String name, String error) {
    return '$name kaydedilemedi: $error';
  }

  @override
  String saved(String name) {
    return '$name kaydedildi';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Dosya seçici açılamadı: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '$name okunamadı. Taşınmış veya silinmiş olabilir.';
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
          'Bu çizimin bazı bölümleri okunamadı ($countString hata). Çizim bilgilerine bakın.',
      one: 'Bu çizimin bazı bölümleri okunamadı (1 hata). Çizim bilgilerine bakın.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'DWG, DXF, DGN, STEP, IGES, SAT veya PDF dosyası değil';

  @override
  String couldNotRead(String name, String error) {
    return '$name okunamadı: $error';
  }

  @override
  String opening(String name) {
    return '$name açılıyor…';
  }

  @override
  String get dropToOpen =>
      'Açmak için bir DWG, DXF, DGN, STEP, IGES, SAT veya PDF dosyası bırakın';

  @override
  String get info => 'Bilgi';

  @override
  String get dismiss => 'Kapat';

  @override
  String repeatCommand(String command) {
    return '$command komutunu yinele';
  }

  @override
  String get undo => 'Geri al';

  @override
  String undoNamed(String label) {
    return 'Geri al: $label';
  }

  @override
  String get redo => 'Yinele';

  @override
  String redoNamed(String label) {
    return 'Yinele: $label';
  }

  @override
  String get deselectAll => 'Tüm seçimi kaldır';

  @override
  String get selectAll => 'Tümünü seç';

  @override
  String get undoPaste => 'Yapıştır';

  @override
  String get propertiesTab => 'Özellikler';

  @override
  String get layersTab => 'Katmanlar';

  @override
  String get zoomOut => 'Uzaklaştır (−)';

  @override
  String get zoomIn => 'Yakınlaştır (+)';

  @override
  String get zoomExtentsHome => 'Kapsama yakınlaştır (Home)';

  @override
  String get zoomExtents => 'Kapsama yakınlaştır';

  @override
  String get zoomSelection => 'Seçime yakınlaştır';

  @override
  String get propertiesAndLayers => 'Özellikler ve katmanlar';

  @override
  String get fileMenu => 'Dosya';

  @override
  String get openFile => 'Aç…';

  @override
  String get save => 'Kaydet';

  @override
  String get saveAsDxf => 'DXF olarak kaydet…';

  @override
  String get saveAsDgn => 'DGN olarak kaydet…';

  @override
  String get addShxFonts => 'Yazı tipleri ekle…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString yazı tipi eklendi',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Bu dosyaların hiçbiri yazı tipi değil';

  @override
  String get language => 'Dil';

  @override
  String get languageSystem => 'Sistem varsayılanı';

  @override
  String get toolSelect => 'Seç';

  @override
  String get toolPan => 'Kaydır';

  @override
  String get toolZoomWindow => 'Pencereye yakınlaştır (Z)';

  @override
  String get toolMeasure => 'Ölç (DI)';

  @override
  String get showLineweights => 'Çizgi kalınlıklarını göster';

  @override
  String get darkBackground => 'Koyu arka plan';

  @override
  String get backgroundColors => 'Arka plan renkleri';

  @override
  String get colorTypedHint =>
      'Bir renk seçin veya #F5F0E1 ya da 245,240,225 gibi yazın. Çizimler ve baskılar değişmez.';

  @override
  String get colorBlack => 'Siyah';

  @override
  String get colorCream => 'Krem';

  @override
  String get displayMenu => 'Görünüm';

  @override
  String get drawingInfo => 'Çizim bilgileri';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Çizim bilgileri ($countString okuyucu iletisi)',
      one: 'Çizim bilgileri (1 okuyucu iletisi)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Çiz ve değiştir';

  @override
  String get paletteDraw => 'Çiz';

  @override
  String get paletteModify => 'Değiştir';

  @override
  String get hintDragZoomBox => 'Yakınlaştırmak için bir kutu sürükleyin';

  @override
  String get hintMeasureFirstClick =>
      'İlk noktaya tıklayın · köşelere kenetlenir';

  @override
  String get hintMeasureFirstTap => 'İlk noktaya dokunun · köşelere kenetlenir';

  @override
  String get hintMeasureSecondClick => 'İkinci noktaya tıklayın';

  @override
  String get hintMeasureSecondTap => 'İkinci noktaya dokunun';

  @override
  String get doneEsc => 'Bitti (Esc)';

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
      other: '$visibleString/$totalString katman',
      one: '$visibleString/1 katman',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString seçili';
  }

  @override
  String get statusGrid => 'IZGARA';

  @override
  String get statusSnap => 'KENET';

  @override
  String get statusPolar => 'KUTUPSAL';

  @override
  String get statusOsnap => 'NKENET';

  @override
  String get statusOrtho => 'ORTO';

  @override
  String get statusGridTooltip => 'Izgara gösterimi (F7)';

  @override
  String get statusSnapTooltip => 'Izgaraya kenetle (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Kutupsal izleme, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Nesne kenetleme (F3)';

  @override
  String get statusOrthoTooltip => 'Orto modu (F8)';

  @override
  String get typeACommand => 'Bir komut yazın';

  @override
  String get typeAValue => 'Bir değer yazın';

  @override
  String get valueHint => 'Değer, x,y veya @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Biçim';

  @override
  String get infoVersion => 'Sürüm';

  @override
  String get infoUnits => 'Birimler';

  @override
  String get infoModelEntities => 'Model nesneleri';

  @override
  String get infoLayers => 'Katmanlar';

  @override
  String get infoBlocks => 'Bloklar';

  @override
  String get infoLayouts => 'Yerleşimler';

  @override
  String get infoNone => 'Yok';

  @override
  String get unitsNotSet => 'Ayarlanmamış';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'İnç',
      'feet': 'Fit',
      'miles': 'Mil',
      'millimeters': 'Milimetre',
      'centimeters': 'Santimetre',
      'meters': 'Metre',
      'kilometers': 'Kilometre',
      'other': 'Birimsiz',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Sorunsuz okundu.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Okuyucu iletileri ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…ve $countString tane daha';
  }

  @override
  String get noSelection => 'Seçim yok';

  @override
  String get currentLayer => 'Geçerli katman';

  @override
  String get selectionHelp =>
      'Özelliklerini görmek ve değiştirmek için nesneleri seçin. Seçmek için tıklayın; pencere seçimi için soldan sağa, kesişen seçim için sağdan sola sürükleyin.';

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

    return 'Tümü ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Genel';

  @override
  String get sectionGeometry => 'Geometri';

  @override
  String get sectionAttributes => 'Nitelikler';

  @override
  String get propLayer => 'Katman';

  @override
  String get propColor => 'Renk';

  @override
  String get propLinetype => 'Çizgi tipi';

  @override
  String get propLineweight => 'Çizgi kalınlığı';

  @override
  String get varies => '*DEĞİŞKEN*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Başlangıç X';

  @override
  String get propStartY => 'Başlangıç Y';

  @override
  String get propEndX => 'Bitiş X';

  @override
  String get propEndY => 'Bitiş Y';

  @override
  String get propLength => 'Uzunluk';

  @override
  String get propAngle => 'Açı';

  @override
  String get propCenterX => 'Merkez X';

  @override
  String get propCenterY => 'Merkez Y';

  @override
  String get propRadius => 'Yarıçap';

  @override
  String get propDiameter => 'Çap';

  @override
  String get propCircumference => 'Çevre';

  @override
  String get propArea => 'Alan';

  @override
  String get propStartAngle => 'Başlangıç açısı';

  @override
  String get propEndAngle => 'Bitiş açısı';

  @override
  String get propArcLength => 'Yay uzunluğu';

  @override
  String get propVertices => 'Köşeler';

  @override
  String get propClosed => 'Kapalı';

  @override
  String get propGlobalWidth => 'Genel genişlik';

  @override
  String get propContents => 'İçerik';

  @override
  String get propHeight => 'Yükseklik';

  @override
  String get propRotation => 'Döndürme';

  @override
  String get propPosition => 'Konum';

  @override
  String get propName => 'Ad';

  @override
  String get propScale => 'Ölçek';

  @override
  String get propScaleX => 'Ölçek X';

  @override
  String get propScaleY => 'Ölçek Y';

  @override
  String get propAttribute => 'Nitelik';

  @override
  String get propTag => 'Etiket';

  @override
  String get propPrompt => 'Soru';

  @override
  String get propDefault => 'Varsayılan';

  @override
  String get propInvisible => 'Görünmez';

  @override
  String get propConstant => 'Sabit';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Kapsam min.';

  @override
  String get propExtentsMax => 'Kapsam maks.';

  @override
  String get editText => 'Metni düzenle';

  @override
  String get editAttributes => 'Nitelikleri düzenle';

  @override
  String get editDefinition => 'Nitelik tanımını düzenle';

  @override
  String hintEditingBlock(String name) {
    return '$name bloğu düzenleniyor. Değişiklikler yerleştirildiği her yerde görünür.';
  }

  @override
  String get closeBlock => 'Bloğu kapat';

  @override
  String get attributesNeedBlock => 'Önce niteliği olan bir blok seçin.';

  @override
  String get editNeedsText => 'Önce bir metin seçin.';

  @override
  String get cut => 'Kes';

  @override
  String get sheetMetal => 'Sac metal';

  @override
  String get sheetNeedsOutline =>
      'Önce kapalı bir kontur seçin. İçindeki kapalı şekiller delik olur.';

  @override
  String get sheetPart => 'Parça';

  @override
  String get sheetThickness => 'Kalınlık';

  @override
  String get sheetBendRadius => 'Büküm yarıçapı';

  @override
  String get sheetKFactor => 'K faktörü';

  @override
  String get sheetAddFlange => 'Flanş ekle';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flanş $numberString';
  }

  @override
  String get sheetDirection => 'Yön';

  @override
  String get sheetUp => 'Yukarı';

  @override
  String get sheetDown => 'Aşağı';

  @override
  String get sheetBendOutside => 'Büküm dışta';

  @override
  String get sheetMaterialOutside => 'Malzeme dışta';

  @override
  String get sheetMaterialInside => 'Malzeme içte';

  @override
  String get sheetStartInset => 'Başlangıç boşluğu';

  @override
  String get sheetEndInset => 'Bitiş boşluğu';

  @override
  String get sheetRelief => 'Büküm boşaltması';

  @override
  String get sheetReliefNone => 'Yok';

  @override
  String get sheetReliefRectangular => 'Dikdörtgen';

  @override
  String get sheetReliefRound => 'Yuvarlatılmış';

  @override
  String get sheetUnbend => 'Bükümü aç';

  @override
  String get sheetFlat => 'Düz';

  @override
  String get sheetFolded => 'Bükülmüş';

  @override
  String get sheetFlatPattern => 'Açınım';

  @override
  String get sheetFlatSize => 'Boyut';

  @override
  String get sheetBendTable => 'Büküm tablosu';

  @override
  String get sheetAllowance => 'Büküm payı';

  @override
  String get sheetDeduction => 'Büküm düşümü';

  @override
  String get sheetProblemOverlap => 'Flanşlar açınımda üst üste biniyor.';

  @override
  String get sheetProblemHoleOutside => 'Bir delik kenarı aşıyor.';

  @override
  String get sheetProblemHoleNearBend =>
      'Bir delik büküme bozulacak kadar yakın.';

  @override
  String get sheetSquared =>
      'Bu parçanın duvarları sac kalınlığı boyunca eğik kesimle birleşiyor. Burada iç kenarları kadar geniş olacak şekilde dik kesildiler.';

  @override
  String sheetCantMake(String reason) {
    return 'Bu üretilemez: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Üst';

  @override
  String get sheetViewFront => 'Ön';

  @override
  String get sheetViewRight => 'Sağ';

  @override
  String get sheetOpenPart => 'Parça aç…';

  @override
  String get sheetPlaceFlat => 'Açınımı çizime yerleştir';

  @override
  String get sheetExportStl => 'Bükülmüş parçayı dışa aktar (STL)…';

  @override
  String get sheetPartFileType => 'Sac metal parçalar';

  @override
  String get exportPdf => 'PDF olarak dışa aktar…';

  @override
  String get print => 'Yazdır…';

  @override
  String get exportPdfTitle => 'PDF olarak dışa aktar';

  @override
  String get printTitle => 'Yazdır';

  @override
  String get exportButton => 'Dışa aktar';

  @override
  String get printPreview => 'Önizleme';

  @override
  String get pdfSheets => 'Paftalar';

  @override
  String get pdfPaper => 'Kâğıt boyutu';

  @override
  String get pdfPaperFromDrawing => 'Çizimdeki gibi';

  @override
  String get pdfPaperFit => 'Çizim kâğıda sığacak şekilde ölçeklenir.';

  @override
  String get pdfColors => 'Renkler';

  @override
  String get pdfColorsDrawn => 'Çizildiği gibi';

  @override
  String get pdfColorsGray => 'Gri tonlama';

  @override
  String get pdfColorsBlack => 'Tümü siyah';

  @override
  String get pdfFileType => 'PDF belgesi';

  @override
  String get preparingPdf => 'PDF hazırlanıyor…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Bu karakterler eklenemedi ve ? olarak görünüyor: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Eklenmeyen görüntüler: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Yazdırılamadı: $error';
  }

  @override
  String get sheetBase => 'Taban';

  @override
  String get sheetAddHem => 'Kenar kıvrımı ekle';

  @override
  String get sheetStartMiter => 'Başlangıç gönyesi';

  @override
  String get sheetEndMiter => 'Bitiş gönyesi';

  @override
  String get sheetReliefWidth => 'Boşaltma genişliği';

  @override
  String get sheetReliefDepth => 'Boşaltma derinliği';

  @override
  String get sheetMeasure => 'Uzunluk başlangıcı';

  @override
  String get sheetMeasureOutside => 'Dış yüzeyler';

  @override
  String get sheetMeasureTangent => 'Büküm sonu';

  @override
  String get sheetMeasureInside => 'İç yüzeyler';

  @override
  String get sheetBendOffset => 'Öteleme';

  @override
  String get sheetEdgeOptions => 'Kenar seçenekleri';

  @override
  String get sheetRadiusType => 'Yarıçap türü';

  @override
  String get sheetRadiusInside => 'İç';

  @override
  String get sheetRadiusOutside => 'Dış';

  @override
  String get sheetAngleType => 'Açı türü';

  @override
  String get sheetAngleBend => 'Büküm açısı';

  @override
  String get sheetAngleIncluded => 'Yüzeyler arası açı';

  @override
  String get sheetBendTangent => 'Büküme teğet';

  @override
  String get sheetStartExtension => 'Başlangıç uzantısı';

  @override
  String get sheetEndExtension => 'Bitiş uzantısı';

  @override
  String get sheetAsPart => 'Parça gibi';

  @override
  String get sheetAddEdge => 'Başka bir kenarı bük';

  @override
  String sheetHole(int number) {
    return 'Delik $number';
  }

  @override
  String get sheetRoundHole => 'Yuvarlak delik';

  @override
  String get sheetRectangularHole => 'Dikdörtgen delik';

  @override
  String get sheetWidth => 'Genişlik';

  @override
  String get sheetStartCorner => 'Başlangıç köşesi';

  @override
  String get sheetEndCorner => 'Bitiş köşesi';

  @override
  String get sheetCornerOpen => 'Açık';

  @override
  String get sheetCornerMeet => 'Kenarlar birleşir';

  @override
  String get sheetCornerCovers => 'Diğerini örter';

  @override
  String get sheetCornerCovered => 'Diğeri örter';

  @override
  String get sheetGap => 'Boşluk';

  @override
  String get sheetCloseCorners => 'Köşeleri kapat';

  @override
  String get propWidth => 'Genişlik';

  @override
  String get propViewLocked => 'Görünüm kilitli';

  @override
  String get propViewOn => 'Açık';

  @override
  String get propFrozenLayers => 'Dondurulmuş katmanlar';

  @override
  String statusHidden(int count) {
    return '$count gizli';
  }

  @override
  String get solids => 'Katılar';

  @override
  String get solidAdd => 'Ekle';

  @override
  String get solidBox => 'Kutu';

  @override
  String get solidWedge => 'Kama';

  @override
  String get solidCylinder => 'Silindir';

  @override
  String get solidCone => 'Koni';

  @override
  String get solidSphere => 'Küre';

  @override
  String get solidTorus => 'Simit';

  @override
  String get solidExtrusion => 'Ekstrüzyon';

  @override
  String get solidRevolution => 'Döndürme';

  @override
  String get solidExtrude => 'Konturu ekstrüde et';

  @override
  String get solidRevolve => 'Konturu döndür';

  @override
  String get solidOutlineHint =>
      'Ekstrüde etmek veya döndürmek için önce çizimde kapalı konturlar seçin. Onlarla birlikte seçilen tek bir çizgi dönme eksenidir.';

  @override
  String get solidTopRadius => 'Üst yarıçap';

  @override
  String get solidTubeRadius => 'Boru yarıçapı';

  @override
  String get solidVolume => 'Hacim';

  @override
  String get solidDelete => 'Katıyı sil';

  @override
  String get solidOpen => 'Katıları aç…';

  @override
  String get solidExportStep => 'STEP dışa aktar…';

  @override
  String get solidExportStl => 'STL dışa aktar…';

  @override
  String get solidNeedsOutline => 'Önce kapalı bir kontur seçin.';

  @override
  String get statusTrack => 'NKİZLE';

  @override
  String get statusTrackTooltip => 'Nesne kenetleme izlemesi (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Ayarlar için sağ tıklayın';
  }

  @override
  String get viewportLeave => 'Sayfaya dön';

  @override
  String get textStyles => 'Yazı stilleri';

  @override
  String get textStyle => 'Yazı stili';

  @override
  String get textStyleEdit => 'Yazı stillerini düzenle';

  @override
  String get propFont => 'Yazı tipi';

  @override
  String get fontDefault => 'Varsayılan yazı tipi';

  @override
  String get fontsOfComputer => 'Bu bilgisayarın yazı tiplerini kullan…';

  @override
  String get fontBold => 'Kalın';

  @override
  String get fontItalic => 'İtalik';

  @override
  String get textFixedHeight => 'Sabit yükseklik (0: sor)';

  @override
  String get textWidthFactor => 'Genişlik çarpanı';

  @override
  String get textSlant => 'Eğim (°)';

  @override
  String get dimStyles => 'Ölçü stilleri';

  @override
  String get dimStyle => 'Ölçü stili';

  @override
  String get dimStyleAuto => 'Otomatik';

  @override
  String get dimStyleNew => 'Yeni stil';

  @override
  String get dimStyleTaken => 'Bu adda bir stil zaten var.';

  @override
  String get dimStyleEdit => 'Ölçü stillerini düzenle';

  @override
  String get dimTextHeight => 'Metin yüksekliği';

  @override
  String get dimArrowSize => 'Ok boyutu';

  @override
  String get dimDecimals => 'Ondalık basamak';

  @override
  String get dimTrailingZeros => 'Sondaki sıfırları göster';

  @override
  String get dimScale => 'Genel ölçek';

  @override
  String get dimFactor => 'Ölçüm çarpanı';

  @override
  String get dimPrefix => 'Ön ek';

  @override
  String get dimSuffix => 'Son ek';

  @override
  String get dimArrowheads => 'Ok uçları';

  @override
  String get dimArrow => 'Ok';

  @override
  String get dimTick => 'Eğik çizgi';

  @override
  String get dimTextPlace => 'Metin konumu';

  @override
  String get dimTextAbove => 'Çizginin üstünde';

  @override
  String get dimTextInLine => 'Çizginin içinde';

  @override
  String get dimTextBelow => 'Çizginin altında';

  @override
  String get dimTextTurn => 'Metin yönü';

  @override
  String get dimTextAlong => 'Çizgi boyunca';

  @override
  String get dimTextLevel => 'Yatay';

  @override
  String get dimLineGap => 'Nesneden uzaklık';

  @override
  String get dimLinePast => 'Çizgiyi aşan uzantı';

  @override
  String get sheetAddJog => 'Kademe ekle';

  @override
  String sheetJog(int number) {
    return 'Kademe $number';
  }

  @override
  String get sheetJogKeeps => 'Parça boyutunu korur';

  @override
  String get sheetJogAdds => 'Parçaya eklenir';

  @override
  String get sheetRoundStamp => 'Yuvarlak kabartma';

  @override
  String get sheetRectangularStamp => 'Dikdörtgen kabartma';

  @override
  String get sheetAddLouvre => 'Panjur';

  @override
  String sheetStamp(int number) {
    return 'Kabartma $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Panjur $number';
  }

  @override
  String get sheetDepth => 'Derinlik';

  @override
  String get sheetCornerRadius => 'Köşe yarıçapı';

  @override
  String get sheetOpenBottom => 'Açık taban';

  @override
  String get sheetMakeStamp => 'Kabartmaya dönüştür';

  @override
  String get sheetDeleteForm => 'Sil';

  @override
  String get sheetProblemFormNoRoom =>
      'Bir kabartma, panjur veya nervür kenara, büküme, deliğe ya da başka bir şekle çok yakın.';

  @override
  String get paperPortrait => 'Dikey';

  @override
  String get paperLandscape => 'Yatay';

  @override
  String get solidUnion => 'Birleşim';

  @override
  String get solidSubtraction => 'Çıkarma';

  @override
  String get solidIntersection => 'Kesişim';

  @override
  String get solidPickOther => 'Birleştirilecek katıya tıklayın.';

  @override
  String get solidPickTool => 'Çıkarılacak katıya tıklayın.';

  @override
  String get solidSeparate => 'Ayır';

  @override
  String get solidPickEdges => 'Önce görünümde kenarlara tıklayın.';

  @override
  String get solidRestoreEdges => 'Kenarları geri yükle';

  @override
  String get view3d => '3B görünüm';

  @override
  String get backToPlan => 'Plana dön';

  @override
  String get viewFrom => 'Bakış yönü';

  @override
  String get viewSouthwest => 'Güneybatı izometrik';

  @override
  String get viewSoutheast => 'Güneydoğu izometrik';

  @override
  String get viewNortheast => 'Kuzeydoğu izometrik';

  @override
  String get viewNorthwest => 'Kuzeybatı izometrik';

  @override
  String get viewBottom => 'Alt';

  @override
  String get viewBack => 'Arka';

  @override
  String get viewLeft => 'Sol';

  @override
  String get styleWireframe => 'Tel kafes';

  @override
  String get styleHidden => 'Gizli çizgi';

  @override
  String get styleShaded => 'Gölgeli';

  @override
  String get styleShadedWithEdges => 'Kenarlı gölgeli';

  @override
  String get importPdf => 'PDF içe aktar…';

  @override
  String get importPdfAsDrawing => 'Çizim olarak içe aktar…';

  @override
  String get importPdfTitle => 'PDF içe aktar';

  @override
  String get importButton => 'İçe aktar';

  @override
  String get importPdfPages => 'Sayfalar';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Bu sayfa ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString sayfanın tümü';
  }

  @override
  String get importPdfScale => 'Ölçek';

  @override
  String get importPdfScaleHelp =>
      'Paftada yazan ölçek; böylece uzunluklar gerçek boyutunda olur.';

  @override
  String get importPdfScaleFound => 'PDF içinde bulundu.';

  @override
  String get importPdfInto => 'Şuraya aktar';

  @override
  String get importPdfInclude => 'Dahil et';

  @override
  String get importPdfText => 'Metin';

  @override
  String get importPdfFills => 'Dolu alanlar';

  @override
  String get importPdfPictures => 'Resimler';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name dosyasından $countString nesne içe aktarıldı',
      one: '$name dosyasından $countString nesne içe aktarıldı',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Bu bir tarama veya resim, bu yüzden çizgileri tek tek düzenlenemez.';

  @override
  String importPdfLeftOut(String items) {
    return 'Atlananlar: $items';
  }

  @override
  String importPdfNothing(String name) {
    return '$name içinde içe aktarılacak bir şey bulunamadı';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name parola korumalı olduğu için açılamıyor';
  }

  @override
  String picturesNotSaved(String files) {
    return 'PDF\'deki şu resimler dosyada yok: $files';
  }

  @override
  String get sketch => 'Eskiz';

  @override
  String get sketchEdit => 'Eskizi düzenle';

  @override
  String get sketchFinish => 'Bitir';

  @override
  String get sketchConflict =>
      'Bu, diğer kısıtlamalar ve ölçülerle birlikte sağlanamaz.';

  @override
  String get sketchNeedless => 'Eskiz bunu zaten sağlıyor, gerekli değil.';

  @override
  String get sketchHintSelect =>
      'Kısıtlamak için çizgilere ve noktalara tıklayın veya onları sürükleyin. Shift seçime ekler.';

  @override
  String get sketchHintLine =>
      'Her çizginin başladığı ve bittiği yere tıklayın. Esc bitirir.';

  @override
  String get sketchHintRectangle => 'Karşılıklı iki köşeye tıklayın.';

  @override
  String get sketchHintCircle =>
      'Önce merkeze, sonra çember üzerinde bir noktaya tıklayın.';

  @override
  String get sketchHintArc =>
      'Yayın iki ucuna, sonra üzerindeki bir noktaya tıklayın.';

  @override
  String get sketchHintFillet =>
      'Yuvarlatmak için iki çizgi arasındaki köşeye tıklayın.';

  @override
  String get sketchHintDimension =>
      'Bir çizgiye, çembere veya iki nesneye, sonra ölçünün yerine tıklayın.';

  @override
  String get sketchCoincident => 'Çakışık';

  @override
  String get sketchParallel => 'Paralel';

  @override
  String get sketchCollinear => 'Eşdoğrusal';

  @override
  String get sketchEqual => 'Eşit';

  @override
  String get sketchSymmetric => 'Simetrik';

  @override
  String get sketchConcentric => 'Eşmerkezli';

  @override
  String get sketchFixed => 'Sabit';

  @override
  String get sketchConstruction => 'Yardımcı çizgi';

  @override
  String get sketchConstraints => 'Kısıtlamalar';

  @override
  String get sketchPickFirst =>
      'Kısıtlamak için çizgi, çember veya nokta seçin.';

  @override
  String get sketchDimensions => 'Ölçüler';

  @override
  String get sketchDefined => 'Tamamen tanımlı';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boyut veya konum hâlâ serbest',
      one: '1 boyut veya konum hâlâ serbest',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Kâğıda sığdır';

  @override
  String get pdfScaleHelp => 'Model için. Yerleşimler kendi ölçeğini korur.';

  @override
  String get pdfCutOff =>
      'Bu ölçekte çizim kâğıttan büyük, bu yüzden kenarları kesildi.';

  @override
  String get pdfArea => 'Modelin bölümü';

  @override
  String get pdfAreaAll => 'Tümü';

  @override
  String get pdfAreaView => 'Pencerede görünen';

  @override
  String get workshopDrawing => 'İmalat resmi';

  @override
  String get workshopDrawingMenu => 'İmalat resmi oluştur…';

  @override
  String get workshopTitle => 'Başlık';

  @override
  String get workshopNumber => 'Resim numarası';

  @override
  String get workshopRevision => 'Revizyon';

  @override
  String get workshopMaterial => 'Malzeme';

  @override
  String get workshopFinish => 'Yüzey işlemi';

  @override
  String get workshopDrawnBy => 'Çizen';

  @override
  String get workshopDate => 'Tarih';

  @override
  String get workshopHidden => 'Gizli çizgiler';

  @override
  String get workshopTangent => 'Büküm başlangıç çizgileri';

  @override
  String get workshopSection => 'Kesit görünüşü';

  @override
  String workshopSectionName(String letters) {
    return 'Kesit $letters';
  }

  @override
  String get workshopIsometric => 'İzometrik';

  @override
  String get workshopBend => 'Büküm';

  @override
  String get workshopSheet => 'Sayfa';

  @override
  String get sketchHintTrim =>
      'Bir çizginin, yayın veya çemberin kesilip atılacak parçasına tıklayın.';

  @override
  String get viewPerspective => 'Perspektif';

  @override
  String get sketchHintNew =>
      'Levha için kapalı bir kontur ya da bükülecek parçanın açık yan görünüşünü çizin.';

  @override
  String get sheetProfile => 'Profil';

  @override
  String get sheetEditProfile => 'Profili düzenle';

  @override
  String get sheetProfileFlip => 'Sac çizginin diğer tarafında';

  @override
  String get sheetProfileDrives => 'Uzunluğunu ve bükümünü profil belirler.';

  @override
  String get assembly => 'Montaj';

  @override
  String assemblyPart(int number) {
    return 'Parça $number';
  }

  @override
  String get assemblyNoParts => 'Bu çizimde 3B parça yok.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parça',
      one: '1 parça',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Seç';

  @override
  String get assemblyDrag => 'Sürükle';

  @override
  String get assemblyFit => 'Oturt';

  @override
  String get assemblySelectHint =>
      'Seçmek için parçalara tıklayın. Başkalarını eklemek için Shift tuşunu basılı tutun.';

  @override
  String get assemblyDragHint =>
      'Bir parçayı, tuttuğunuz yüzey boyunca kaydırmak için sürükleyin.';

  @override
  String get assemblyFitFirst =>
      'Taşınacak parçanın bir yüzeyine, deliğine veya kenarına tıklayın.';

  @override
  String assemblyFitSecond(String part) {
    return 'Başka bir parçada gideceği yere tıklayın. $part taşınacak.';
  }

  @override
  String get assemblyRefused => 'Bu, önceki oturtmalarla birlikte yapılamaz.';

  @override
  String get assemblyDistance => 'Aradaki mesafe';

  @override
  String get assemblyFlip => 'Ters çevir';

  @override
  String get assemblyNoneSelected => 'Parça seçilmedi';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parça seçildi',
      one: '1 parça seçildi',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Taşı';

  @override
  String get assemblyAngle => 'Açı';

  @override
  String assemblyTurn(String axis) {
    return '$axis çevresinde döndür';
  }

  @override
  String get assemblyTurned => 'Döndür';

  @override
  String get assemblyCopies => 'Sıralı kopyalar';

  @override
  String get assemblyCount => 'Kopya sayısı';

  @override
  String get assemblySpacing => 'Aralık';

  @override
  String get assemblyCopy => 'Kopyala';

  @override
  String get assemblyCheck => 'Denetim';

  @override
  String get assemblyClashes => 'Çakışmaları denetle';

  @override
  String get assemblyNoClash => 'Çakışan parça yok.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parça çifti çakışıyor',
      one: '1 parça çifti çakışıyor',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parçanın yüzeyinde boşluklar var, bu yüzden onlar için denetim kesin değil.',
      one: '1 parçanın yüzeyinde boşluklar var, bu yüzden onun için denetim kesin değil.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'En az $depth derinlikte';
  }

  @override
  String get assemblyPartsList => 'Parça listesi';

  @override
  String get assemblyItem => 'No.';

  @override
  String get assemblyName => 'Ad';

  @override
  String get assemblyQuantity => 'Adet';

  @override
  String get assemblySize => 'Dış ölçüler';

  @override
  String get assemblyCopyList => 'Metin olarak kopyala';

  @override
  String get lasercutMenu => 'Lazer kesim dosyası oluştur…';

  @override
  String get lasercutFile => 'Lazer kesim dosyası';

  @override
  String get lasercutQuantity => 'Adet';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString katı dışarıda bırakıldı: tek bir sacdan bükülmemişler.',
      one: '1 katı dışarıda bırakıldı: tek bir sacdan bükülmemiş.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Burada kesilecek sac metal parça yok. Bir parça seçin veya 3D parçanın bulunduğu çizimi açın.';

  @override
  String get visualStyle => 'Görsel stil';

  @override
  String get styleRealistic => 'Gerçekçi';

  @override
  String get styleConceptual => 'Kavramsal';

  @override
  String get styleShadesOfGray => 'Gri tonları';

  @override
  String get styleXRay => 'X-ışını';

  @override
  String get styleSketchy => 'Eskiz';

  @override
  String get styleNeedsViewport => 'Önce bir görünüm penceresi seçin.';

  @override
  String get editPart => 'Parçayı düzenle';

  @override
  String get turnOffLayer => 'Kapat';

  @override
  String get sheetNewPart => 'Yeni parça';

  @override
  String get sheetHistory => 'Geçmiş';

  @override
  String get sheetExport => 'Dışa aktar';

  @override
  String get sheetClickEdge => 'Parçanın bir kenarına tıklayın.';

  @override
  String get sheetRename => 'Yeniden adlandır';

  @override
  String get sheetRollBack => 'Buraya kadar geri al';

  @override
  String get sheetShowWhole => 'Parçanın tamamını göster';

  @override
  String get sheetLeaveOut => 'Gizle';

  @override
  String get sheetPutBack => 'Geri getir';

  @override
  String get sheetFeatureMenu => 'Seçenekler';

  @override
  String get sheetOtherStep => 'Burada değiştirilemez';

  @override
  String get snapNextPoint => 'Sonraki nokta için kenetleme';

  @override
  String get copyHistory => 'Geçmişi kopyala';

  @override
  String get solidFaceAdd => 'Yüzeye ekle';

  @override
  String get solidFaceCut => 'Yüzeyden kes';

  @override
  String get solidPickFace =>
      'Üzerine eskiz çizmek için düz bir yüzeye tıklayın.';

  @override
  String get solidFaceGone =>
      'Bunun çizildiği yüzey artık yok, bu yüzden olduğu yerde kalıyor.';

  @override
  String get solidSketchHint => 'Bir veya daha fazla kapalı dış hat çizin.';

  @override
  String get closeTab => 'Sekmeyi kapat';

  @override
  String get closeOtherTabs => 'Diğerlerini kapat';

  @override
  String get closeTabsToRight => 'Sağdaki sekmeleri kapat';

  @override
  String get closeAllTabs => 'Tümünü kapat';

  @override
  String get sortTabsByName => 'Sekmeleri ada göre sırala';

  @override
  String get viewAllTabs => 'Tüm sekmeleri görüntüle';

  @override
  String get openTabs => 'Açık sekmeler';

  @override
  String get tabs => 'Sekmeler';

  @override
  String get selectTabs => 'Sekmeleri seç';

  @override
  String get searchTabs => 'Sekmelerde ara';

  @override
  String get clearTabSearch => 'Aramayı temizle';

  @override
  String get noMatchingTabs => 'Eşleşen sekme yok';

  @override
  String get closeSelectedTabs => 'Seçilenleri kapat';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString açık';
  }

  @override
  String get saveCopies => 'Kopyaları kaydet';

  @override
  String get saveChangesTitle => 'Değişiklikler kaydedilsin mi?';

  @override
  String get dontSave => 'Kaydetme';

  @override
  String get saveAll => 'Tümünü kaydet';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString belgede kaydedilmemiş değişiklikler var.',
      one: 'Bir belgede kaydedilmemiş değişiklikler var.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Klasörde göster';

  @override
  String get couldNotShowInFolder => 'Dosya klasöründe gösterilemedi.';

  @override
  String get sheetAddBend => 'Büküm ekle';

  @override
  String sheetBend(int number) {
    return 'Büküm $number';
  }

  @override
  String get sheetFromEdge => 'Kenardan uzaklık';

  @override
  String get partFinishTip => 'Parçayı çizime koy ve geri dön';

  @override
  String get partSaveFile => 'Parça dosyasına kaydet…';

  @override
  String get dockLeft => 'Sola sabitle';

  @override
  String get dockRight => 'Sağa sabitle';

  @override
  String get dockTop => 'Üste sabitle';

  @override
  String get dockBottom => 'Alta sabitle';

  @override
  String get dockFloat => 'Kayan yap';

  @override
  String get dockCollapse => 'Daralt';

  @override
  String get dockExpand => 'Genişlet';

  @override
  String get dockReset => 'Panel düzenini sıfırla';

  @override
  String get panels => 'Paneller';

  @override
  String get commandLinePanel => 'Komut satırı';

  @override
  String get solidThroughAll => 'Tümünün içinden';

  @override
  String get assemblyFits => 'Oturtmalar';

  @override
  String get assemblyRemoveFit => 'Oturtmayı kaldır';

  @override
  String get assemblyFixed => 'Yerinde sabit';

  @override
  String get photoTitle => 'Fotoğraftan çiz';

  @override
  String get photoSheet => 'İşaret sayfası';

  @override
  String get photoFile => 'Fotoğraf';

  @override
  String get photoStepPrint => 'İşaret sayfasını tam boyutta yazdırın.';

  @override
  String get photoStepLay =>
      'Parçayı karelerin arasına düz koyun, ışık her yandan yumuşak gelsin. Sert gölgeler kenarları kaydırır.';

  @override
  String get photoStepTake =>
      'Fotoğrafı yukarıdan, tüm kareler görünecek şekilde çekin.';

  @override
  String get photoRulerAcross => 'Cetvel, enine';

  @override
  String get photoRulerDown => 'Cetvel, boyuna';

  @override
  String get photoRulerHelp =>
      'Yazıcılar boyutu nadiren korur. Basılı iki çizgiyi ölçüp cetveldeki değeri girin.';

  @override
  String get photoEdge => 'Kenar koyuluğu';

  @override
  String get photoRound => 'Ölçüleri yuvarla';

  @override
  String get photoLeaveOut => 'Dışarıda bırakmak için bir deliğe tıklayın.';

  @override
  String get photoMakePart => 'Sac parça oluştur';

  @override
  String get photoPlace => 'Çizime ekle';

  @override
  String get photoUnreadable =>
      'Bu resim burada açılamıyor. JPEG veya PNG deneyin.';

  @override
  String get photoNoSheet =>
      'İşaret sayfası bulunamadı. En az dört kare net ve tam görünür olmalı.';

  @override
  String get photoNotFlat =>
      'Kareler hizalı değil. Sayfayı düz koyup fotoğrafı yeniden çekin.';

  @override
  String get photoNoPart =>
      'Sayfada parça bulunamadı. Kenar koyuluğunu değiştirin.';

  @override
  String get photoCutOff =>
      'Parça karelerin üzerine taşıyor. Daha büyük bir sayfa kullanın veya parçayı ortaya alın.';

  @override
  String sheetCut(int number) {
    return 'Kesim $number';
  }

  @override
  String get scanOpen => 'Aç';

  @override
  String get scanUnits => 'Dosyadaki birimler';

  @override
  String get scanUp => 'Yukarı';

  @override
  String scanSize(String size) {
    return 'Boyut: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString nokta',
      one: '1 nokta',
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
      other: '$countString üçgen',
      one: '1 üçgen',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Çok fazla nokta var, bu yüzden her $countString noktadan 1’i gösteriliyor.';
  }

  @override
  String get scanCompressed =>
      'Sıkıştırılmış LAZ taramaları açılamaz. LAS olarak dışa aktarın.';

  @override
  String get scanEmpty => 'İçinde nokta yok.';

  @override
  String get scanUnreadable =>
      'Dosya hasarlı veya DartCAD’in bildiği bir tarama türü değil.';

  @override
  String scanKeepBeside(String files) {
    return 'Bu taramayı çizimle aynı klasörde tutun: $files';
  }

  @override
  String get ribbonHome => 'Giriş';

  @override
  String get ribbonInsert => 'Ekle';

  @override
  String get ribbonAnnotate => 'Açıklama';

  @override
  String get ribbonView => 'Görünüm';

  @override
  String get ribbonOutput => 'Çıktı';

  @override
  String get ribbonLayout => 'Yerleşim';

  @override
  String get ribbonBlock => 'Blok düzenleyici';

  @override
  String get ribbonCollapse => 'Şeridi daralt';

  @override
  String get ribbonExpand => 'Şeridi genişlet';

  @override
  String get ribbonSelection => 'Seçim';

  @override
  String get ribbonUtilities => 'Yardımcılar';

  @override
  String get ribbonClipboard => 'Pano';

  @override
  String get ribbonMarkup => 'İşaretleme';

  @override
  String get ribbonCombine => 'Birleştir';

  @override
  String get ribbonEdges => 'Kenarlar';

  @override
  String get ribbonNavigate => 'Gezin';

  @override
  String get ribbonViews2d => '2B görünüşler';

  @override
  String get ribbonViewports => 'Görünüm pencereleri';

  @override
  String get toolPolarArray => 'Kutupsal dizi';

  @override
  String get toolDimLinear => 'Doğrusal';

  @override
  String get toolDimAligned => 'Hizalı';

  @override
  String get toolDimOrdinate => 'Ordinat';

  @override
  String get toolDimContinue => 'Devam';

  @override
  String get toolDimBaseline => 'Taban çizgisi';

  @override
  String get toolLayerIsolate => 'Katmanları yalıt';

  @override
  String get toolLayerRestore => 'Katmanları geri getir';

  @override
  String get toolLayerOff => 'Katmanları kapat';

  @override
  String get toolCopyClip => 'Panoya kopyala';

  @override
  String get toolList => 'Liste';

  @override
  String get toolCoordinates => 'Koordinatlar';

  @override
  String get toolCalculator => 'Hesap makinesi';

  @override
  String get toolFind => 'Bul';

  @override
  String get toolNewLayout => 'Yeni yerleşim';

  @override
  String get toolModelSpace => 'Penceredeki model';

  @override
  String get toolFilletEdge => 'Kenarı yuvarla';

  @override
  String get toolChamferEdge => 'Kenara pah kır';

  @override
  String get ribbonBends => 'Bükümler';

  @override
  String get ribbonCutouts => 'Delikler ve kabartmalar';

  @override
  String get ribbonCustomize => 'Şeridi özelleştir';

  @override
  String get ribbonCustomizeHint =>
      'Araçları ve bölümleri istediğiniz yere sürükleyin veya eklemek için bir araca çift tıklayın.';

  @override
  String get ribbonFindTool => 'Araç bul';

  @override
  String get ribbonAdd => 'Şeride ekle';

  @override
  String get ribbonRemove => 'Şeritten kaldır';

  @override
  String get ribbonLarge => 'Büyük düğme';

  @override
  String get ribbonMoveUp => 'Yukarı taşı';

  @override
  String get ribbonMoveDown => 'Aşağı taşı';

  @override
  String get ribbonNewTab => 'Yeni sekme';

  @override
  String get ribbonNewGroup => 'Yeni bölüm';

  @override
  String get ribbonShowTab => 'Bu sekmeyi göster';

  @override
  String get ribbonHideTab => 'Bu sekmeyi gizle';

  @override
  String get ribbonReset => 'Standarda sıfırla';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get sheetAddBead => 'Nervür';

  @override
  String sheetBead(int number) {
    return 'Nervür $number';
  }

  @override
  String get sheetSection => 'Kesit';

  @override
  String get sheetSectionRound => 'Yuvarlak';

  @override
  String get sheetSectionFlat => 'Düz taban';

  @override
  String get sheetSectionV => 'V biçimli';

  @override
  String get moveToNewWindow => 'Yeni pencereye taşı';

  @override
  String get newWindow => 'Yeni pencere';

  @override
  String get newView => 'Bu çizimin yeni görünümü';

  @override
  String partEditing(String name) {
    return '$name düzenleniyor';
  }

  @override
  String get paperTitle => 'Çizimden aktar';

  @override
  String get paperStepTake =>
      'Bir tarama veya kâğıdın dört köşesi görünecek şekilde yukarıdan çekilmiş bir fotoğraf açın.';

  @override
  String get paperStepSize =>
      'Kâğıt boyutunu seçin veya bir çizginin gerçek uzunluğunu girin.';

  @override
  String get paperOther => 'Diğer';

  @override
  String get paperCorners => 'Köşeleri taşı';

  @override
  String get paperUseCorners => 'Bu köşeleri kullan';

  @override
  String get paperCornersHelp =>
      'Her tutamağı kâğıdın bir köşesinin yakınına sürükleyin. Sonra kâğıdın kenarına oturur.';

  @override
  String get paperSmooth => 'Titrek çizgileri düzelt';

  @override
  String get paperLetters => 'Harfleri koru';

  @override
  String get paperLength => 'Uzunluk';

  @override
  String get paperDiameter => 'Çap';

  @override
  String get paperRadius => 'Yarıçap';

  @override
  String get paperSizeHelp =>
      'Ölçeği belirlemek için bir çizgiye tıklayıp gerçek uzunluğunu girin.';

  @override
  String get paperNoLines => 'Çizgi bulunamadı. Kenar koyuluğunu değiştirin.';

  @override
  String get sheetAddStiffener => 'Destek kaburgası';

  @override
  String sheetStiffener(int number) {
    return 'Destek kaburgası $number';
  }

  @override
  String get sheetAlongBend => 'Büküm boyunca mesafe';

  @override
  String get sheetStiffenerLength => 'Her kenarın uzunluğu';

  @override
  String get ribbonModify3d => '3B değiştir';

  @override
  String get ribbonRotateAxis => 'Doğru çevresinde döndür';

  @override
  String get namedSizes => 'Adlandırılmış ölçüler';

  @override
  String get namedSizesHint =>
      'Bir ölçü sayı, ad veya width / 2 - 1.5 gibi bir formül olabilir. Burada değiştirin, onu kullanan her şey uyum sağlar.';

  @override
  String get namedSizesFormula => 'Ölçü veya formül';

  @override
  String get namedSizesValue => 'Değer';

  @override
  String get sheetBendRule => 'Açınım yöntemi';

  @override
  String get sheetOtherBends => 'Diğer bükümler';

  @override
  String sheetEditBendTable(int count) {
    return 'Büküm tablosunu düzenle ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Tabloda olmayan bükümler: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Her kalınlık, iç yarıçap ve açı için ölçülen bükümler. Aradaki yarıçaplar ve açılar hesaplanır.';

  @override
  String get importCsv => 'CSV içe aktar…';

  @override
  String get exportCsv => 'CSV dışa aktar…';

  @override
  String get sheetBendTableColumns =>
      'İlk satır sütunları adlandırmalıdır: Thickness, Radius, Angle ve K-factor, Allowance veya Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return '$line. satır bir büküm değil.';
  }

  @override
  String get history3d => 'Parçalar ve geçmiş';

  @override
  String get historyFilterHint => 'Parçaları ve adımları filtrele';

  @override
  String get historyNone => 'Bu çizimde 3B parça yok.';

  @override
  String get historyNoMatch => 'Eşleşen parça veya adım yok.';

  @override
  String get historyEditPart => 'Parçayı düzenle';

  @override
  String get historyHide => 'Gizle';

  @override
  String get historyShow => 'Göster';

  @override
  String get scanAdd => '3B tarama ekle';

  @override
  String get scanFileType => '3B taramalar';

  @override
  String get ribbonScans => '3B taramalar';

  @override
  String get agents => 'Yapay zekâ aracıları (MCP)';

  @override
  String get agentsAllow =>
      'Bu bilgisayardaki aracıların DartCAD\'i kullanmasına izin ver';

  @override
  String get agentsAbout =>
      'Yalnızca bu bilgisayarda anahtarı olan programlar bağlanabilir. Bir aracı bir dosyayı değiştirmeden önce DartCAD size sorar.';

  @override
  String get agentsConnect =>
      'Claude Code\'u bağlamak için bunu bir terminalde bir kez çalıştırın:';

  @override
  String get agentsCopy => 'Komutu kopyala';

  @override
  String get agentsNewKey => 'Yeni anahtar';

  @override
  String agentsFailed(String error) {
    return 'Aracılar bağlanamıyor: $error';
  }

  @override
  String get agentsReplaceTitle =>
      'Aracının bu dosyayı değiştirmesine izin verilsin mi?';

  @override
  String agentsReplaceBody(String path) {
    return 'Bir aracı $path dosyasının üzerine kaydetmek istiyor. Dosyanın şimdiki içeriği kaybolur.';
  }

  @override
  String get viewportOtherView => 'Başka görünüm';

  @override
  String get viewportCurrentView => 'Geçerli 3B görünüm';

  @override
  String get viewportsFilter => 'Görünüm penceresi bul';

  @override
  String get viewportsNone => 'Bu düzende henüz görünüm penceresi yok.';

  @override
  String get viewportsNoMatch => 'Eşleşen görünüm penceresi yok.';

  @override
  String get viewportsOnLayout =>
      'Görünüm pencerelerini görmek için bir düzen açın.';

  @override
  String get viewportShowAll => 'Modelin tamamını göster';

  @override
  String get viewportWorkInside => 'İçinde çalış';

  @override
  String get solidSlant => 'Eğim';

  @override
  String get solidSlantDirection => 'Eğim yönü';

  @override
  String get solidSmooth => 'Yumuşak kenarlar';

  @override
  String get solidSquareStart => 'Altta dik';

  @override
  String get solidSquareEnd => 'Üstte dik';

  @override
  String get stepAdd => 'STEP/IGES/SAT dosyası ekle';

  @override
  String get stepFileType => 'STEP/IGES/SAT dosyaları';

  @override
  String get blockNameTaken => 'Bu adda bir blok zaten var.';

  @override
  String get blocksFilter => 'Blok bul';

  @override
  String get blocksNoMatch => 'Eşleşen blok yok.';

  @override
  String get blockOptions => 'Blok seçenekleri';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Çizime $count kez yerleştirildi',
      one: 'Çizime $count kez yerleştirildi',
      zero: 'Çizimde kullanılmıyor',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Yaylarda büküm başına açı (°)';

  @override
  String get sheetShellSeam => 'Ek yerinin yönü (°)';

  @override
  String get sheetShellOutside => 'Konturlar dış taraftır';

  @override
  String get linksTitle => 'Dış referanslar';

  @override
  String get linksReload => 'Tümünü yeniden yükle';

  @override
  String get linkOpen => 'Dosyayı aç';

  @override
  String get linkFind => 'Dosyayı bul…';

  @override
  String get linkBind => 'Bu çizime kat';

  @override
  String get linkChanged => 'Dosya değişti';

  @override
  String get linkMissing => 'Dosya bulunamadı';

  @override
  String get linkOutside =>
      'Daha önce açılmamış bir klasörde: Dosyayı bul’u kullanın';

  @override
  String get linkUnreadable => 'Dosya okunamıyor';

  @override
  String linksChanged(String names) {
    return 'Değişen dosyalar: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Yeniden yüklendi: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Yüklenemeyen referans dosyaları: $names';
  }

  @override
  String get linksShow => 'Göster';

  @override
  String get linkSelf => 'Bir çizim kendisini gösteremez.';

  @override
  String get chamferBy => 'Boyut ölçütü';

  @override
  String get chamferEqual => 'Eşit mesafeler';

  @override
  String get chamferTwo => 'İki mesafe';

  @override
  String get chamferAngle => 'Mesafe ve açı';

  @override
  String get chamferSwap => 'Tarafları değiştir';

  @override
  String get chamferSecond => 'İkinci mesafe';

  @override
  String get toolThread => 'Diş';

  @override
  String get threadSize => 'Diş ölçüsü';

  @override
  String get threadPitch => 'Hatve';

  @override
  String get threadWhole => 'Tüm uzunluk';

  @override
  String get threadRemove => 'Dişi kaldır';

  @override
  String get devTools => 'Geliştirici araçları';

  @override
  String sheetBody(int number) {
    return 'Birleştirilmiş katı $number';
  }

  @override
  String get threadNone => 'Yok';

  @override
  String get solidPulled => 'Çekilen yüz';

  @override
  String get solidPushed => 'İtilen yüz';

  @override
  String get cutViewOff => 'Kesmeyi kapat';

  @override
  String get shellRemove => 'Yeniden doldur';

  @override
  String get propDensity => 'Yoğunluk (g/cm³)';

  @override
  String get propWeight => 'Ağırlık (kg)';

  @override
  String get crashTitle => 'DartCAD son kullanımda çöktü';

  @override
  String get crashQuestion =>
      'Sorunu çözmemize yardımcı olmak için bu raporu göndermek ister misiniz? Yalnızca aşağıdaki bilgiler gönderilecek.';

  @override
  String get crashSend => 'Gönder';

  @override
  String get crashDecline => 'Gönderme';

  @override
  String get crashSent => 'Çökme raporu gönderildi';

  @override
  String get crashFailure =>
      'Rapor gönderilemedi. Bağlantınızı kontrol edip tekrar deneyin.';

  @override
  String get privacyPolicy => 'Gizlilik politikası';

  @override
  String get crashWebTitle => 'DartCAD son kullanımda bir hatayla karşılaştı';

  @override
  String get saveAsDwg => 'DWG olarak kaydet…';

  @override
  String get dwgCheckFile =>
      'DWG olarak kaydetme yeni bir özelliktir. Kopyayı kullanmadan önce hedef CAD programında kontrol edin.';

  @override
  String get dwgInUse => 'Bu dosya açık';

  @override
  String get dwgChooseAnother => 'Başka bir ad seç';

  @override
  String get dwgTransparency => 'Saydamlığını kaybeden nesneler ve katmanlar';

  @override
  String get dwgClip => 'Kırpma sınırları';

  @override
  String get dwgLinks => 'Nesneler arasındaki bağlantılar';

  @override
  String get dwgPartEdits => 'Kopya, parçadaki tüm değişiklikleri içermeyecek.';

  @override
  String get dwgOtherData =>
      'Diğer programların kaydettiği ve DartCAD’in göstermediği veriler';

  @override
  String get dwgCopyTitle => 'DWG kopyası kaydedilsin mi?';

  @override
  String get dwgNearestColor =>
      '255 standart renkten en yakınıyla değiştirilen renkler';

  @override
  String get dwgRenamed => 'Yeniden adlandırılan öğeler';

  @override
  String get dwgViewportLayers => 'Görünüm penceresinin katman ayarları';

  @override
  String get dwgSolidEdges => 'Yalnızca kenarları kaydedilen 3B katılar';

  @override
  String get dwgSolidFaces => '3B katıların yüzleri';

  @override
  String dwgCheckLinks(String names) {
    return 'Kopyadaki şu referans yolları doğrulanamadı\n$names';
  }
}
