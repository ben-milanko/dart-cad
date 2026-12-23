// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class DartCadViewerLocalizationsTr extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get cancel => 'İptal';

  @override
  String get create => 'Oluştur';

  @override
  String get clear => 'Temizle';

  @override
  String get layersTitle => 'Katmanlar';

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
  String get newLayer => 'Yeni katman';

  @override
  String get layersShowAll => 'Tümü';

  @override
  String get layersShowNone => 'Hiçbiri';

  @override
  String get layersFilterHint => 'Katmanları filtrele';

  @override
  String get noLayers => 'Katman yok';

  @override
  String get noLayersMatch => 'Eşleşen katman yok';

  @override
  String get layerNameLabel => 'Ad';

  @override
  String get layerNameEmpty => 'Bir ad girin';

  @override
  String get layerNameTaken => 'Bu adda bir katman zaten var';

  @override
  String get currentLayerTooltip =>
      'Geçerli katman: yeni nesneler buraya eklenir';

  @override
  String get lockedLayerTooltip => 'Kilitli: seçilemez';

  @override
  String get showOnlyThisLayer => 'Yalnızca bu katmanı göster';

  @override
  String get makeLayerCurrent => 'Geçerli yap';

  @override
  String get lockLayer => 'Kilitle';

  @override
  String get unlockLayer => 'Kilidi aç';

  @override
  String get layerColor => 'Renk';

  @override
  String get layerOptions => 'Katman seçenekleri';

  @override
  String get undoLayerColor => 'Katman rengi';

  @override
  String get undoLockLayer => 'Katmanı kilitle';

  @override
  String get undoUnlockLayer => 'Katman kilidini aç';

  @override
  String get freezeLayer => 'Dondur';

  @override
  String get thawLayer => 'Çöz';

  @override
  String get renameLayer => 'Yeniden adlandır';

  @override
  String get deleteLayer => 'Sil';

  @override
  String get deleteLayerBlocked =>
      '0 katmanı, geçerli katman ve kullanılan katmanlar silinemez';

  @override
  String get frozenLayerTooltip =>
      'Donduruldu: üzerine yerleştirilen bloklarla birlikte gizli';

  @override
  String get undoFreezeLayer => 'Katmanı dondur';

  @override
  String get undoThawLayer => 'Katmanı çöz';

  @override
  String get undoRenameLayer => 'Katmanı yeniden adlandır';

  @override
  String get undoDeleteLayer => 'Katmanı sil';

  @override
  String get undoLayerVisibility => 'Katman görünürlüğü';

  @override
  String get colorByLayer => 'KatmanaGöre';

  @override
  String get colorByBlock => 'BloğaGöre';

  @override
  String get colorRed => 'Kırmızı';

  @override
  String get colorYellow => 'Sarı';

  @override
  String get colorGreen => 'Yeşil';

  @override
  String get colorCyan => 'Camgöbeği';

  @override
  String get colorBlue => 'Mavi';

  @override
  String get colorMagenta => 'Eflatun';

  @override
  String get colorWhite => 'Beyaz';

  @override
  String get colorGray => 'Gri';

  @override
  String get colorLightGray => 'Açık gri';

  @override
  String get linetypeContinuous => 'Sürekli';

  @override
  String get lineweightDefault => 'Varsayılan';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Blok: $name';
  }

  @override
  String get formatUnknown => 'Bilinmiyor';

  @override
  String get osnapEndpoint => 'Son nokta';

  @override
  String get osnapMidpoint => 'Orta nokta';

  @override
  String get osnapCenter => 'Merkez';

  @override
  String get osnapQuadrant => 'Çeyrek';

  @override
  String get osnapNode => 'Düğüm';

  @override
  String get osnapInsertion => 'Ekleme noktası';

  @override
  String get osnapIntersection => 'Kesişim';

  @override
  String get osnapPerpendicular => 'Dik';

  @override
  String get osnapNearest => 'En yakın';

  @override
  String polarReadout(String angle) {
    return 'Kutupsal $angle°';
  }

  @override
  String get entityLine => 'Çizgi';

  @override
  String get entityPoint => 'Nokta';

  @override
  String get entityCircle => 'Daire';

  @override
  String get entityArc => 'Yay';

  @override
  String get entityEllipse => 'Elips';

  @override
  String get entityPolyline => 'Çoklu çizgi';

  @override
  String get entity3dPolyline => '3B çoklu çizgi';

  @override
  String get entitySolid => 'Katı';

  @override
  String get entity3dFace => '3B yüz';

  @override
  String get entitySpline => 'Eğri';

  @override
  String get entityText => 'Metin';

  @override
  String get entityMText => 'Çok satırlı metin';

  @override
  String get entityDimension => 'Ölçü';

  @override
  String get entityBlockReference => 'Blok başvurusu';

  @override
  String get entityViewport => 'Görünüm penceresi';

  @override
  String get entityHatch => 'Tarama';

  @override
  String get entityLeader => 'Kılavuz çizgisi';

  @override
  String get entityImage => 'Görüntü';

  @override
  String get entityWipeout => 'Örtme';

  @override
  String get entityMultiline => 'Çoklu çizgi';

  @override
  String get entityConstructionLine => 'Yapı çizgisi';

  @override
  String get entityRay => 'Işın';

  @override
  String get entityTolerance => 'Tolerans';

  @override
  String get entityAttributeDefinition => 'Nitelik tanımı';

  @override
  String get commandLine => 'Çizgi';

  @override
  String get commandPolyline => 'Çoklu çizgi';

  @override
  String get commandCircle => 'Daire';

  @override
  String get commandArc => 'Yay';

  @override
  String get commandRectangle => 'Dikdörtgen';

  @override
  String get commandText => 'Metin';

  @override
  String get commandAttribute => 'Nitelik';

  @override
  String get commandBlock => 'Blok';

  @override
  String get commandInsert => 'Blok ekle';

  @override
  String get commandEditBlock => 'Bloğu düzenle';

  @override
  String get commandUpdateAttributes => 'Nitelikleri güncelle';

  @override
  String get commandPoint => 'Nokta';

  @override
  String get commandPolygon => 'Çokgen';

  @override
  String get commandDimension => 'Ölçü';

  @override
  String get commandHatch => 'Tarama';

  @override
  String get commandMove => 'Taşı';

  @override
  String get commandCut => 'Kes';

  @override
  String get commandCopyBase => 'Taban noktasıyla kopyala';

  @override
  String get commandPaste => 'Yapıştır';

  @override
  String get commandPasteOriginal => 'Özgün koordinatlara yapıştır';

  @override
  String get keywordOriginal => 'Özgün';

  @override
  String get noteClipboardEmpty => 'Hiçbir şey kopyalanmadı';

  @override
  String get helpCopyclip => 'Nesneleri panoya kopyalar';

  @override
  String get helpCutclip => 'Nesneleri panoya taşır';

  @override
  String get helpCopybase => 'Nesneleri taban noktasıyla panoya kopyalar';

  @override
  String get helpPasteclip => 'Kopyalananı işaretçiye yapıştırır';

  @override
  String get helpPasteorig => 'Kopyalananı eski yerine yapıştırır';

  @override
  String get commandCopy => 'Kopyala';

  @override
  String get commandRotate => 'Döndür';

  @override
  String get commandScale => 'Ölçekle';

  @override
  String get commandMirror => 'Ayna';

  @override
  String get commandOffset => 'Öteleme';

  @override
  String get commandStretch => 'Esnet';

  @override
  String get commandTrim => 'Budama';

  @override
  String get commandExtend => 'Uzat';

  @override
  String get commandFillet => 'Yuvarla';

  @override
  String get commandChamfer => 'Pah';

  @override
  String get commandBreak => 'Kır';

  @override
  String get commandArray => 'Dizi';

  @override
  String get commandJoin => 'Birleştir';

  @override
  String get commandExplode => 'Patlat';

  @override
  String get commandMatchProperties => 'Özellikleri eşle';

  @override
  String get commandErase => 'Sil';

  @override
  String get helpLine => 'Çizgi parçaları çiz';

  @override
  String get helpPline => 'Çoklu çizgi çiz';

  @override
  String get helpCircle => 'Merkez ve yarıçapla daire';

  @override
  String get helpArc => 'Üç noktadan geçen yay';

  @override
  String get helpRectang => 'İki köşeyle dikdörtgen';

  @override
  String get helpEllipse => 'Eksenleriyle elips';

  @override
  String get helpPolygon => 'Merkez veya kenarla düzgün çokgen';

  @override
  String get helpText => 'Tek satırlı metin';

  @override
  String get helpMtext => 'Bir kutu içinde kaydırılan çok satırlı metin';

  @override
  String get helpPoint => 'Nokta';

  @override
  String get helpAttdef => 'Her blok başvurusunda kendi değeri olan metin';

  @override
  String get helpBlock =>
      'Nesnelerden tekrar tekrar eklenebilen bir blok oluştur';

  @override
  String get helpInsert => 'Bir blok ekle';

  @override
  String get helpBedit => 'Bir bloğu yerleştirildiği her yerde değiştir';

  @override
  String get helpBclose => 'Düzenlenen bloktan çık';

  @override
  String get helpAttsync =>
      'Yerleştirilmiş bloklara bloklarının şimdiki niteliklerini ver';

  @override
  String get helpDimlinear => 'Yatay veya dikey ölçü';

  @override
  String get helpDimaligned => 'İki noktaya hizalı ölçü';

  @override
  String get helpHatch => 'Bir alanı veya kapalı nesneleri doldur';

  @override
  String get helpStretch => 'Kesişen penceredeki noktaları esnet';

  @override
  String get helpMatchprop => 'Bir nesnenin özelliklerini diğerlerine kopyala';

  @override
  String get helpJoin =>
      'Bağlı çizgileri, yayları ve çoklu çizgileri birleştir';

  @override
  String get helpMove => 'Nesneleri taşı';

  @override
  String get helpCopy => 'Nesneleri kopyala';

  @override
  String get helpRotate => 'Nesneleri döndür';

  @override
  String get helpScale => 'Nesneleri ölçekle';

  @override
  String get helpMirror => 'Nesnelerin aynasını al';

  @override
  String get helpOffset => 'Çizgi, daire, yay ve çoklu çizgileri ötele';

  @override
  String get helpTrim => 'Nesneleri kesişimlerinden buda';

  @override
  String get helpExtend => 'Çizgi, yay ve çoklu çizgileri en yakın sınıra uzat';

  @override
  String get helpFillet =>
      'Çizgi, yay, daire veya çoklu çizgi parçaları arasındaki köşeyi yuvarla veya keskinleştir';

  @override
  String get helpChamfer => 'İki çizgi arasındaki köşeye pah kır';

  @override
  String get helpBreak => 'Nesnenin bir bölümünü kaldır veya nesneyi böl';

  @override
  String get helpExplode => 'Blokları ve çoklu çizgileri parçalarına ayır';

  @override
  String get helpArray => 'Nesneleri satır ve sütunlara kopyala';

  @override
  String get helpArraypolar => 'Nesneleri bir merkez etrafında kopyala';

  @override
  String get helpErase => 'Nesneleri sil';

  @override
  String get helpUndo => 'Son değişikliği geri al';

  @override
  String get helpRedo => 'Yinele';

  @override
  String get helpZoom => 'Kapsama veya pencereye yakınlaştır';

  @override
  String get helpDist => 'Mesafe ölç';

  @override
  String get promptFirstPoint => 'İlk noktayı belirtin';

  @override
  String get promptNextPoint => 'Sonraki noktayı belirtin';

  @override
  String get promptStartPoint => 'Başlangıç noktasını belirtin';

  @override
  String get promptCenterPoint => 'Merkez noktasını belirtin';

  @override
  String get promptRadius => 'Yarıçapı belirtin (değer yazın veya nokta seçin)';

  @override
  String get promptArcStart => 'Yayın başlangıç noktasını belirtin';

  @override
  String get promptArcSecond => 'Yayın ikinci noktasını belirtin';

  @override
  String get promptArcEnd => 'Yayın bitiş noktasını belirtin';

  @override
  String get promptFirstCorner => 'İlk köşeyi belirtin';

  @override
  String get promptOtherCorner =>
      'Diğer köşeyi belirtin (veya @genişlik,yükseklik)';

  @override
  String get promptEllipseAxisStart => 'Eksenin uç noktasını belirtin';

  @override
  String get promptEllipseAxisEnd => 'Eksenin diğer uç noktasını belirtin';

  @override
  String get promptEllipseCenter => 'Elipsin merkezini belirtin';

  @override
  String get promptEllipseOther => 'Diğer eksene olan mesafeyi belirtin';

  @override
  String promptPolygonSides(String count) {
    return 'Kenar sayısını girin <$count>';
  }

  @override
  String get promptPolygonCenter => 'Çokgenin merkezini belirtin';

  @override
  String get promptPolygonFit =>
      'Dairenin içine mi, çevresine mi çizilsin? <İçine>';

  @override
  String get promptPolygonEdgeStart => 'Kenarın ilk uç noktasını belirtin';

  @override
  String get promptPolygonEdgeEnd => 'Kenarın ikinci uç noktasını belirtin';

  @override
  String get promptPoint => 'Bir nokta belirtin';

  @override
  String get promptTextStart => 'Metnin başlangıç noktasını belirtin';

  @override
  String promptTextHeight(String height) {
    return 'Yüksekliği belirtin <$height>';
  }

  @override
  String get promptTextRotation => 'Metnin döndürme açısını belirtin <0>';

  @override
  String promptTextStyle(String name) {
    return 'Yazı stili adını girin <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '$name adında bir yazı stili yok';
  }

  @override
  String get promptEnterText => 'Metni girin';

  @override
  String get promptAttributeTag => 'Niteliğin etiketini girin (boşluksuz adı)';

  @override
  String get promptAttributeQuestion =>
      'Blok eklenirken sorulacak soruyu girin ya da soru yoksa Enter\'a basın';

  @override
  String get promptAttributeDefault =>
      'Varsayılan değeri girin ya da yoksa Enter\'a basın';

  @override
  String get promptBlockName => 'Blok için bir ad girin';

  @override
  String promptRedefineBlock(String name) {
    return '\"$name\" bloğu zaten var. Her yerde değiştirilsin mi? <Hayır>';
  }

  @override
  String get promptInsertName => 'Eklenecek bloğun adını girin';

  @override
  String get promptEditBlock => 'Düzenlenecek bloğun adını girin';

  @override
  String get promptSyncBlock => 'Başvuruları güncellenecek bloğun adını girin';

  @override
  String get promptInsertionPoint => 'Ekleme noktasını belirtin';

  @override
  String get promptMtextCorner => 'Karşı köşeyi belirtin (veya genişlik yazın)';

  @override
  String get promptMtextNext => 'Sonraki satırı girin (bitirmek için Enter)';

  @override
  String get promptSelectObjects => 'Nesneleri seçin';

  @override
  String get promptBasePoint => 'Baz noktasını belirtin';

  @override
  String get promptSecondPoint => 'İkinci noktayı belirtin';

  @override
  String get promptSecondPointOrEnter =>
      'İkinci noktayı belirtin (bitirmek için Enter)';

  @override
  String get promptRotationAngle => 'Döndürme açısını belirtin';

  @override
  String get promptScaleFactor => 'Ölçek faktörünü belirtin';

  @override
  String get promptMirrorFirst => 'Ayna çizgisinin ilk noktasını belirtin';

  @override
  String get promptMirrorSecond => 'Ayna çizgisinin ikinci noktasını belirtin';

  @override
  String get promptEraseSource => 'Kaynak nesneler silinsin mi? <Hayır>';

  @override
  String get promptOffsetDistance => 'Öteleme mesafesini belirtin';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Öteleme mesafesini belirtin <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Ötelenecek nesneyi seçin (bitirmek için Enter)';

  @override
  String get promptOffsetSide => 'Öteleme yönündeki noktayı belirtin';

  @override
  String get promptTrimSelect =>
      'Budanacak nesneyi seçin (bitirmek için Enter)';

  @override
  String get promptExtendSelect =>
      'Uzatılacak nesneyi seçin (bitirmek için Enter)';

  @override
  String promptFilletRadius(String radius) {
    return 'Yuvarlama yarıçapını belirtin <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'İlk nesneyi seçin (yarıçap $radius)';
  }

  @override
  String get promptFilletSecond => 'İkinci nesneyi seçin';

  @override
  String get promptChamferSecond => 'İkinci çizgiyi seçin';

  @override
  String promptChamferDistance1(String distance) {
    return 'İlk pah mesafesini belirtin <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'İkinci pah mesafesini belirtin <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'İlk çizgiyi seçin (mesafeler $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Kırılacak nesneyi seçin';

  @override
  String get promptBreakFirst => 'İlk kırma noktasını belirtin';

  @override
  String get promptBreakSecond =>
      'İkinci kırma noktasını belirtin (@ boşluksuz böler)';

  @override
  String get promptArrayRows => 'Satır sayısını girin <1>';

  @override
  String get promptArrayColumns => 'Sütun sayısını girin <4>';

  @override
  String get promptArrayRowGap => 'Satırlar arası mesafeyi belirtin';

  @override
  String get promptArrayColumnGap => 'Sütunlar arası mesafeyi belirtin';

  @override
  String get promptPolarCenter => 'Dizinin merkez noktasını belirtin';

  @override
  String get promptPolarCount => 'Öğe sayısını girin <6>';

  @override
  String get promptPolarAngle => 'Doldurulacak açıyı belirtin <360>';

  @override
  String get promptDimFirst => 'İlk uzatma çizgisinin başlangıcını belirtin';

  @override
  String get promptDimSecond =>
      'İkinci uzatma çizgisinin başlangıcını belirtin';

  @override
  String get promptDimLocation => 'Ölçü çizgisinin konumunu belirtin';

  @override
  String promptHatchPick(String pattern) {
    return 'Taranacak alanın içine tıklayın ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Kapalı sınırları seçin, taramak için Enter ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Kesişen pencerenin ilk köşesini belirtin';

  @override
  String get promptStretchOpposite => 'Karşı köşeyi belirtin';

  @override
  String get promptMatchSource => 'Kaynak nesneyi seçin';

  @override
  String get promptMatchDestination =>
      'Hedef nesneleri seçin (bitirmek için Enter)';

  @override
  String get keywordClose => 'Kapat';

  @override
  String get keywordUndo => 'Geri al';

  @override
  String get keywordYes => 'Evet';

  @override
  String get keywordNo => 'Hayır';

  @override
  String get keywordRadius => 'Yarıçap';

  @override
  String get keywordCenter => 'Merkez';

  @override
  String get keywordEdge => 'Kenar';

  @override
  String get keywordInscribed => 'İçine';

  @override
  String get keywordCircumscribed => 'Çevresine';

  @override
  String get keywordHeight => 'Yükseklik';

  @override
  String get keywordDistance => 'Mesafe';

  @override
  String get keywordFirst => 'İlk nokta';

  @override
  String get keywordSolid => 'Dolu';

  @override
  String get keywordLines => 'Çizgiler';

  @override
  String get keywordCross => 'Çapraz';

  @override
  String get noteOffsetNothing =>
      'Bu mesafede nesneden geriye bir şey kalmıyor.';

  @override
  String get noteNoBoundary => 'Bu yönde sınır yok.';

  @override
  String get noteNoCuttingEdge => 'Nesne bir kesme kenarıyla kesişmiyor.';

  @override
  String get noteFilletUnsupported =>
      'FILLET çizgi, yay, daire ve 2B çoklu çizgilerle çalışır.';

  @override
  String get noteFilletFailed => 'Bu yarıçapta bir yuvarlatma oraya sığmıyor.';

  @override
  String get noteChamferFailed =>
      'Çizgiler paralel veya bu mesafeler için çok kısa.';

  @override
  String get noteBreakUnsupported =>
      'BREAK çizgi, yay, daire, elips ve çoklu çizgilerle çalışır.';

  @override
  String get noteBreakFailed => 'Bu noktalar arasında kırılacak bir şey yok.';

  @override
  String get noteNothingExplodes => 'Seçimde patlatılabilecek nesne yok.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString nesne patlatılamadı.',
      one: '1 nesne patlatılamadı.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Seçilen nesneler kapalı bir alanı çevrelemiyor.';

  @override
  String get noteHatchNoArea => 'O noktanın çevresinde kapalı alan yok.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sınırda $countString boşluk var, en genişi $size, konumu $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'Seçimde uç uca bağlanan nesne yok.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString nesne bir çoklu çizgide birleştirildi.',
      one: '1 nesne bir çoklu çizgide birleştirildi.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Bu, bir blok adı olamaz.';

  @override
  String noteBlockInItself(String name) {
    return '\"$name\" bloğu kendisini içeremez.';
  }

  @override
  String get noteNoBlocks =>
      'Bu çizimde blok yok. BLOCK ile bir tane oluşturun.';

  @override
  String noteNoSuchBlock(String name) {
    return '\"$name\" adlı bir blok yok.';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString blok başvurusu güncellendi.',
      zero: 'Güncellenecek bir şey yok.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Komut: $name';
  }

  @override
  String get historyCancel => '*İptal*';

  @override
  String historyUndid(String label) {
    return 'Geri alındı: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Bilinmeyen komut \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Geçersiz giriş \"$input\".';
  }

  @override
  String get undoEdit => 'Düzenle';

  @override
  String get undoAdd => 'Ekle';

  @override
  String get undoProperties => 'Özellikler';

  @override
  String get undoGripEdit => 'Tutamaç düzenleme';

  @override
  String get promptAreaObject => 'Kapalı bir nesne seçin';

  @override
  String get keywordObject => 'Nesne';

  @override
  String noteArea(String area, String perimeter) {
    return 'Alan $area, çevre $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Toplam alan $area';
  }

  @override
  String get noteAreaNotClosed => 'Bu nesne kapalı olmadığından alanı yok.';

  @override
  String get helpArea => 'Alan ve çevre ölç';

  @override
  String get helpFind => 'Çizimde metin bul';

  @override
  String get findHint => 'Metin bul';

  @override
  String get findNoMatches => 'Eşleşme yok';

  @override
  String get findPrevious => 'Önceki eşleşme (Shift+Enter)';

  @override
  String get findNext => 'Sonraki eşleşme (Enter)';

  @override
  String get findClose => 'Kapat (Esc)';

  @override
  String get keywordAngle => 'Açı';

  @override
  String get keywordDiameter => 'Çap';

  @override
  String get keywordDirection => 'Yön';

  @override
  String get keywordHalfwidth => 'Yarı genişlik';

  @override
  String get keywordLength => 'Uzunluk';

  @override
  String get keywordPoints => 'Noktalar';

  @override
  String get keywordReference => 'Referans';

  @override
  String get keywordSecond => 'İkinci nokta';

  @override
  String get keywordWidth => 'Genişlik';

  @override
  String get promptCircleFirst => 'Dairenin ilk noktasını belirtin';

  @override
  String get promptCircleSecond => 'Dairenin ikinci noktasını belirtin';

  @override
  String get promptCircleThird => 'Dairenin üçüncü noktasını belirtin';

  @override
  String get promptDiameter => 'Çapı belirtin (değer yazın veya nokta seçin)';

  @override
  String get promptDiameterFirst => 'Çapın ilk uç noktasını belirtin';

  @override
  String get promptDiameterSecond => 'Çapın ikinci uç noktasını belirtin';

  @override
  String promptWidthStart(String width) {
    return 'Başlangıç genişliğini belirtin <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Bitiş genişliğini belirtin <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Başlangıç yarı genişliğini belirtin <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Bitiş yarı genişliğini belirtin <$width>';
  }

  @override
  String get promptSegmentLength => 'Parçanın uzunluğunu belirtin';

  @override
  String get promptArcAngle => 'İç açıyı belirtin';

  @override
  String get promptArcRadius => 'Yayın yarıçapını belirtin';

  @override
  String get promptArcDirection => 'Yayın başlangıç yönünü belirtin';

  @override
  String get promptChordLength => 'Kirişin uzunluğunu belirtin';

  @override
  String get promptChordDirection => 'Kirişin yönünü belirtin';

  @override
  String get promptReferenceAngle => 'Referans açısını belirtin <0>';

  @override
  String get promptReferenceLength => 'Referans uzunluğunu belirtin <1>';

  @override
  String get promptNewAngle => 'Yeni açıyı belirtin';

  @override
  String get promptNewLength => 'Yeni uzunluğu belirtin';

  @override
  String notePolylineWidth(String width) {
    return 'Geçerli çizgi genişliği: $width';
  }

  @override
  String get keywordAll => 'Tümü';

  @override
  String get keywordLast => 'Son';

  @override
  String get keywordPrevious => 'Önceki';

  @override
  String get keywordExtents => 'Kapsam';

  @override
  String get promptZoom => 'Bir kutu sürükleyin veya 2x gibi bir ölçek yazın';

  @override
  String get keywordFence => 'Çit';

  @override
  String get keywordBase => 'Baz';

  @override
  String get keywordExit => 'Çıkış';

  @override
  String get promptStretchPoint => 'Esnetme noktasını belirtin';

  @override
  String get promptRemoveObjects => 'Seçimden çıkarılacak nesneleri seçin';

  @override
  String get commandLengthen => 'Uzat';

  @override
  String get commandDivide => 'Böl';

  @override
  String get commandMeasure => 'Ölç';

  @override
  String get commandAlign => 'Hizala';

  @override
  String get helpLengthen =>
      'Çizgi, yay ve sürekli çizgilerin uzunluğunu değiştir';

  @override
  String get helpDivide => 'Bir nesnenin eşit parçaları arasına nokta koy';

  @override
  String get helpMeasure => 'Bir nesne boyunca eşit aralıklarla nokta koy';

  @override
  String get helpAlign => 'Nesneleri noktalara hizalamak için taşı ve döndür';

  @override
  String get keywordDelta => 'Fark';

  @override
  String get keywordDynamic => 'Dinamik';

  @override
  String get keywordPercent => 'Yüzde';

  @override
  String get keywordTotal => 'Toplam';

  @override
  String get promptLengthenFirst =>
      'Uzunluğun nasıl değişeceğini veya görmek için bir nesne seçin';

  @override
  String get promptLengthenSelect =>
      'Değiştirilecek nesneyi seçin (bitirmek için Enter)';

  @override
  String get promptLengthenEnd => 'Yeni uç noktayı belirtin';

  @override
  String get promptLengthenDelta => 'Uzunluk farkını girin';

  @override
  String get promptLengthenDeltaAngle => 'Açı farkını girin';

  @override
  String get promptLengthenPercent => 'Şimdiki uzunluğun yüzdesini girin';

  @override
  String get promptLengthenTotal => 'Toplam uzunluğu girin';

  @override
  String get promptLengthenTotalAngle => 'Toplam açıyı girin';

  @override
  String noteLength(String length) {
    return 'Uzunluk $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Uzunluk $length, iç açı $angle';
  }

  @override
  String get noteLengthenFailed => 'Nesne bu uzunlukta olamaz';

  @override
  String get noteLengthenUnsupported =>
      'Yalnızca çizgiler, yaylar ve açık sürekli çizgiler uzatılabilir';

  @override
  String get noteLengthenArcsOnly => 'Yalnızca yaylar açıyla uzatılabilir';

  @override
  String get promptDivideSelect => 'Bölünecek nesneyi seçin';

  @override
  String get promptDivideCount => 'Parça sayısını girin';

  @override
  String get promptMeasureSelect => 'Ölçülecek nesneyi seçin';

  @override
  String get promptMeasureStep => 'Parça uzunluğunu girin';

  @override
  String get noteDivideUnsupported => 'Bu nesne boyunca nokta konamaz';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Eklenen nokta: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Birinci kaynak noktayı belirtin';

  @override
  String get promptAlignTo1 => 'Birinci hedef noktayı belirtin';

  @override
  String get promptAlignFrom2 =>
      'İkinci kaynak noktayı belirtin (yalnızca taşımak için Enter)';

  @override
  String get promptAlignTo2 => 'İkinci hedef noktayı belirtin';

  @override
  String get promptAlignFrom3 =>
      'Üçüncü kaynak noktayı belirtin (devam etmek için Enter)';

  @override
  String get promptAlignTo3 => 'Üçüncü hedef noktayı belirtin';

  @override
  String get promptAlignScale =>
      'Nesneler hizalama noktalarına göre ölçeklensin mi? <Hayır>';

  @override
  String get helpMview => 'Modeli bir yerleşimde, görünüm penceresinde göster';

  @override
  String get keywordFit => 'Sığdır';

  @override
  String get noteViewportOnLayout =>
      'Görünüm pencereleri bir yerleşime konur. Önce bir yerleşim açın.';

  @override
  String get commandSelectSimilar => 'Benzerlerini seç';

  @override
  String get commandIsolateObjects => 'Nesneleri yalıt';

  @override
  String get commandHideObjects => 'Nesneleri gizle';

  @override
  String get commandShowHidden => 'Gizli nesneleri göster';

  @override
  String get helpSelectSimilar => 'Seçilenlere benzeyen nesneleri seç';

  @override
  String get helpIsolateObjects => 'Seçilen nesneler dışında her şeyi gizle';

  @override
  String get helpLayiso => 'Yalnızca seçilen nesnelerin katmanlarını göster';

  @override
  String get helpLayuniso =>
      'LAYISO ile gizlenen veya kilitlenen katmanları geri getir';

  @override
  String get helpLayoff => 'Seçilen nesnelerin katmanlarını kapat';

  @override
  String get keywordSettings => 'Ayarlar';

  @override
  String get keywordOff => 'Kapat';

  @override
  String promptSimilarBy(String properties) {
    return 'Aynı tür ve: $properties';
  }

  @override
  String get promptLayisoOthers => 'Diğer katmanlar';

  @override
  String get noteNothingHidden => 'Gizli nesne yok';

  @override
  String get noteNoIsolatedLayers => 'Geri getirilecek katman yok';

  @override
  String get keywordLayer => 'Katman';

  @override
  String get keywordColor => 'Renk';

  @override
  String get keywordLinetype => 'Çizgi tipi';

  @override
  String get keywordLineweight => 'Çizgi kalınlığı';

  @override
  String get keywordName => 'Ad';

  @override
  String get keywordLock => 'Kilitle';

  @override
  String get commandDonut => 'Halka';

  @override
  String get helpSpline => 'Noktalardan geçen düzgün eğri';

  @override
  String get helpXline => 'Uçları olmayan yapı çizgisi';

  @override
  String get helpRay => 'Bir noktadan başlayıp bitmeyen çizgi';

  @override
  String get helpDonut => 'Dolu halka veya disk';

  @override
  String get helpList => 'Nesnelerin katmanını, konumunu ve boyutunu göster';

  @override
  String get helpId => 'Bir noktanın koordinatlarını göster';

  @override
  String get helpCal => 'Bir işlemi hesapla';

  @override
  String get promptExpression => 'Bir işlem yazın';

  @override
  String get keywordHorizontal => 'Yatay';

  @override
  String get keywordVertical => 'Dikey';

  @override
  String get keywordBisect => 'Açıortay';

  @override
  String get keywordThrough => 'Noktadan';

  @override
  String get keywordMethod => 'Yöntem';

  @override
  String get keywordFitPoints => 'Uydurma';

  @override
  String get keywordControl => 'Kontrol';

  @override
  String get promptThroughPoint => 'Geçiş noktasını belirtin';

  @override
  String get promptXlineAngle => 'Çizginin açısını girin <0>';

  @override
  String get promptSelectLine => 'Düz bir çizgi seçin';

  @override
  String get promptAngleVertex => 'Açının köşe noktasını belirtin';

  @override
  String get promptAngleStart => 'Açının başlangıç noktasını belirtin';

  @override
  String get promptAngleEnd => 'Açının bitiş noktasını belirtin';

  @override
  String get promptOffsetOrThrough => 'Öteleme mesafesini belirtin <Noktadan>';

  @override
  String get noteNotALine => 'Bu nesne düz bir çizgi değil';

  @override
  String get promptSplineMethod =>
      'Uydurma noktalarından mı, kontrol noktalarıyla mı çizilsin?';

  @override
  String get promptFirstControlPoint => 'İlk kontrol noktasını belirtin';

  @override
  String get promptNextControlPoint => 'Sonraki kontrol noktasını belirtin';

  @override
  String get promptStartTangent =>
      'Başlangıç teğetini belirtin (doğal uç için Enter)';

  @override
  String get promptEndTangent =>
      'Bitiş teğetini belirtin (doğal uç için Enter)';

  @override
  String promptDonutInner(String diameter) {
    return 'İç çapı belirtin <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Dış çapı belirtin <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Halkanın merkezini belirtin (bitirmek için Enter)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Nesneler: $countString, toplam uzunluk $length';
  }

  @override
  String get helpDimradius => 'Bir dairenin veya yayın yarıçapı';

  @override
  String get helpDimdiameter => 'Bir dairenin veya yayın çapı';

  @override
  String get helpDimangular =>
      'Çizgiler arasındaki, bir yayın veya bir köşedeki açı';

  @override
  String get helpDimordinate => 'Bir noktanın X veya Y koordinatı';

  @override
  String get helpDimcontinue => 'Son ölçüden devam eden ardışık ölçüler';

  @override
  String get helpDimbaseline => 'Son ölçüyle aynı başlangıçtan ölçüler';

  @override
  String get keywordAligned => 'Hizalı';

  @override
  String get keywordAngular => 'Açısal';

  @override
  String get keywordOrdinate => 'Koordinat';

  @override
  String get keywordContinue => 'Devam';

  @override
  String get keywordBaseline => 'Taban çizgisi';

  @override
  String get keywordSelect => 'Seç';

  @override
  String get keywordXdatum => 'X koordinatı';

  @override
  String get keywordYdatum => 'Y koordinatı';

  @override
  String get promptDimArc => 'Yay veya daire seçin';

  @override
  String get promptDimAngle =>
      'Yay, daire veya çizgi seçin (köşe belirtmek için Enter)';

  @override
  String get promptDimSecondLine => 'İkinci çizgiyi seçin';

  @override
  String get promptDimVertex => 'Açının köşesini belirtin';

  @override
  String get promptDimAngleFirst => 'Açının ilk uç noktasını belirtin';

  @override
  String get promptDimAngleSecond => 'Açının ikinci uç noktasını belirtin';

  @override
  String get promptDimArcLocation => 'Ölçü yayının konumunu belirtin';

  @override
  String get promptDimFeature => 'Ölçülecek noktayı belirtin';

  @override
  String get promptDimLeaderEnd => 'Kılavuz çizgisinin uç noktasını belirtin';

  @override
  String get promptDimSelect =>
      'Devam edilecek ölçüyü, kullanılacak ucun yakınından seçin';

  @override
  String get noteDimArc => 'Bir yay veya daire seçin.';

  @override
  String get noteDimAngle => 'Bir yay, daire veya çizgi seçin.';

  @override
  String get noteDimLine => 'Bir çizgi seçin.';

  @override
  String get noteDimParallel => 'Bu çizgiler paralel, aralarında açı yok.';

  @override
  String get noteDimNone => 'Henüz devam edilecek bir ölçü yok.';

  @override
  String get noteDimContinue => 'Yarıçap ve çap ölçülerinden devam edilemez.';

  @override
  String get commandPedit => 'Çoklu çizgiyi düzenle';

  @override
  String get helpPedit =>
      'Çoklu çizgiyi düzenle: birleştirme, genişlik, köşeler, eğriler';

  @override
  String get keywordOpen => 'Aç';

  @override
  String get keywordDecurve => 'Düzleştir';

  @override
  String get keywordReverse => 'Ters çevir';

  @override
  String get keywordAddVertex => 'Köşe ekle';

  @override
  String get keywordRemoveVertex => 'Köşe kaldır';

  @override
  String get keywordMultiple => 'Birden çok';

  @override
  String get promptPedit => 'Bir çoklu çizgi, çizgi veya yay seçin';

  @override
  String get promptPeditOption =>
      'Neyin değişeceğini seçin (bitirmek için Enter)';

  @override
  String get promptPeditWidth => 'Tüm parçalar için yeni genişliği belirtin';

  @override
  String get promptAddVertex =>
      'Köşe eklenecek yerde çoklu çizgiye tıklayın (bitince Enter)';

  @override
  String get promptPlaceVertex => 'Yeni köşenin yerini belirtin';

  @override
  String get promptRemoveVertex =>
      'Kaldırılacak köşeye tıklayın (bitince Enter)';

  @override
  String get notePeditUnsupported =>
      'Yalnızca çoklu çizgiler, çizgiler ve yaylar böyle düzenlenebilir';

  @override
  String get notePeditNoCurve => 'Bir eğri için en az üç nokta gerekir';

  @override
  String get noteVertexNeeded => 'Çoklu çizginin kalan köşelerine ihtiyacı var';

  @override
  String get osnapTangent => 'Teğet';

  @override
  String get osnapNone => 'Yok';

  @override
  String noteNoSnap(String snap) {
    return 'Burada bulunamadı: $snap';
  }

  @override
  String get noteHeightIgnored => 'Z değeri yok sayıldı';

  @override
  String get helpMspace =>
      'Yerleşimin bir görünüm penceresinde model üzerinde çalış';

  @override
  String get helpPspace => 'Görünüm penceresinden yerleşime dön';

  @override
  String get noteNoViewport =>
      'Bu yerleşimde çalışılacak görünüm penceresi yok. MVIEW ile bir tane çizin.';

  @override
  String get freezeInViewport => 'Bu görünüm penceresinde dondur';

  @override
  String get thawInViewport => 'Bu görünüm penceresinde çöz';

  @override
  String get keywordStyle => 'Stil';

  @override
  String get newLayout => 'Yeni yerleşim';

  @override
  String get copyLayout => 'Yerleşimi kopyala';

  @override
  String get renameLayout => 'Yerleşimi yeniden adlandır';

  @override
  String get deleteLayout => 'Yerleşimi sil';

  @override
  String get pageSetup => 'Sayfa yapısı';

  @override
  String get layoutMenu => 'Yerleşim seçenekleri';

  @override
  String get layoutNameTaken => 'Bu adda bir yerleşim var';

  @override
  String get layoutNameInvalid =>
      'Ad 255 karakterden uzun olamaz ve şunları içeremez: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revizyon bulutu';

  @override
  String get commandOverkill => 'Yinelenenleri kaldır';

  @override
  String get commandPurge => 'Temizle';

  @override
  String get helpCloud => 'Bir değişikliğin çevresine revizyon bulutu';

  @override
  String get helpOverkill => 'Yinelenen ve çakışan nesneleri kaldır';

  @override
  String get helpPurge =>
      'Hiçbir şeyin kullanmadığı blokları, katmanları ve stilleri kaldır';

  @override
  String get keywordArcLength => 'Yay uzunluğu';

  @override
  String get keywordRectangular => 'Dikdörtgen';

  @override
  String get keywordPolygonal => 'Çokgen';

  @override
  String get keywordBlocks => 'Bloklar';

  @override
  String get keywordLayers => 'Katmanlar';

  @override
  String get keywordLinetypes => 'Çizgi tipleri';

  @override
  String get keywordTextStyles => 'Yazı stilleri';

  @override
  String get keywordDimStyles => 'Ölçü stilleri';

  @override
  String promptCloudArc(String length) {
    return 'Yay uzunluğunu belirtin <$length>';
  }

  @override
  String get promptCloudObject => 'Buluta dönüşecek nesneyi seçin';

  @override
  String get promptPurge => 'Neyin kaldırılacağını seçin (bitirmek için Enter)';

  @override
  String get noteCloudUnsupported => 'Bu nesne buluta dönüştürülemez';

  @override
  String get noteNoDuplicates => 'Yinelenen veya çakışan nesne bulunamadı';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Kaldırılan yinelenenler: $duplicatesString, başkalarıyla birleştirilenler: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Kaldırılacak kullanılmayan bir şey yok';

  @override
  String noteUnused(String list) {
    return 'Kullanılmayan: $list';
  }

  @override
  String notePurged(String list) {
    return 'Kaldırılan: $list';
  }

  @override
  String get promptBlocksAlong => 'Bloklar nesneye göre döndürülsün mü? <Evet>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Eklenen bloklar: $countString';
  }

  @override
  String get commandClipViewport => 'Görünüm penceresini kırp';

  @override
  String get helpVpclip => 'Bir görünüm penceresini başka bir şekle kırp';

  @override
  String get promptViewport => 'Bir görünüm penceresi seçin';

  @override
  String get promptViewportShape =>
      'Görünüm penceresinin kenarı için kapalı bir nesne seçin';

  @override
  String get noteViewportShape =>
      'Bir görünüm penceresi, paftada düz duran kapalı bir çoklu çizgiye, daireye, elipse veya kapalı bir eğriye göre kırpılabilir.';

  @override
  String get keywordDelete => 'Sil';

  @override
  String get promptLeaderStart => 'Okun gösterdiği noktayı belirtin';

  @override
  String get promptLeaderNext =>
      'Sonraki noktayı belirtin (notu yazmak için Enter)';

  @override
  String get promptLeaderText => 'Notu girin (not yoksa Enter)';

  @override
  String get helpLeader => 'Notlu ok';

  @override
  String get promptPolyline2d => 'Bir 2B çoklu çizgi seçin';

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

    return 'Değiştirilen köşe: $doneString, olduğu gibi bırakılan: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER çizgilerle ve aynı 2B çoklu çizginin iki parçasıyla çalışır.';

  @override
  String get keywordArea => 'Alan';

  @override
  String get keywordDimensions => 'Boyutlar';

  @override
  String promptLineWidth(String width) {
    return 'Çizgi genişliğini belirtin <$width>';
  }

  @override
  String get promptRectArea => 'Dikdörtgenin alanını girin';

  @override
  String get promptRectWidth => 'Dikdörtgenin genişliğini belirtin';

  @override
  String get promptRectHeight => 'Dikdörtgenin yüksekliğini belirtin';

  @override
  String get promptRectSide =>
      'Dikdörtgenin köşenin hangi tarafında olacağını tıklayın';

  @override
  String get keywordTwoTangents => '2 teğet, yarıçap';

  @override
  String get keywordThreeTangents => '3 teğet';

  @override
  String get promptTangentFirst => 'Dairenin değdiği ilk nesneyi seçin';

  @override
  String get promptTangentSecond => 'Dairenin değdiği ikinci nesneyi seçin';

  @override
  String get promptTangentThird => 'Dairenin değdiği üçüncü nesneyi seçin';

  @override
  String promptTangentRadius(String radius) {
    return 'Dairenin yarıçapını belirtin <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Daire çizgilere, yaylara, dairelere ve 2B çoklu çizgilere değebilir.';

  @override
  String get noteNoTangentCircle => 'Bu nesnelere değen böyle bir daire yok.';

  @override
  String get commandExtrude => 'Ekstrüde et';

  @override
  String get commandRevolve => 'Döndürerek oluştur';

  @override
  String get commandSweep => 'Süpür';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Bir konturu yükselterek katı oluşturur';

  @override
  String get helpRevolve =>
      'Bir konturu eksen etrafında döndürerek katı oluşturur';

  @override
  String get helpSweep => 'Bir konturu yol boyunca götürerek katı oluşturur';

  @override
  String get helpLoft => 'Üst üste duran konturlar arasında katı oluşturur';

  @override
  String get keywordTaper => 'Koniklik';

  @override
  String promptExtrudeHeight(String height) {
    return 'Ekstrüzyon yüksekliğini belirtin <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Koniklik açısını belirtin <$angle>';
  }

  @override
  String get promptAxisStart => 'Eksenin başlangıcını belirtin';

  @override
  String get promptAxisEnd => 'Eksenin sonunu belirtin';

  @override
  String get promptAxisObject => 'Eksen olarak bir çizgi seçin';

  @override
  String promptRevolveAngle(String angle) {
    return 'Dönme açısını belirtin <$angle>';
  }

  @override
  String get promptSweepPath => 'Süpürme yolunu seçin';

  @override
  String get notePathUnsupported =>
      'Yol bir çizgi, eğri, helis veya 2B çoklu çizgi olabilir. 3B çoklu çizgiler ve eğimli çizgiler henüz çalışmıyor.';

  @override
  String get promptLoftSection =>
      'Kapalı konturları aşağıdan yukarıya seçin (bitince Enter)';

  @override
  String get promptLoftTip => 'Katının bittiği noktayı belirtin';

  @override
  String promptLoftHeight(String number, String distance) {
    return '$number. konturun öncekinin üzerindeki yüksekliğini belirtin <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Kapalı bir kontur gerekli: daire, kapalı çoklu çizgi veya birleşen çizgi ve yaylar.';

  @override
  String noteSolidFailed(String reason) {
    return 'Katı oluşturulamıyor: $reason';
  }

  @override
  String get commandUnion => 'Birleşim';

  @override
  String get commandSubtract => 'Çıkarma';

  @override
  String get commandIntersect => 'Kesişim';

  @override
  String get helpUnion => 'Katıları tek katıda birleştirir';

  @override
  String get helpSubtract => 'Katıları başka katılardan çıkarır';

  @override
  String get helpIntersect => 'Yalnızca katıların ortak kısmını bırakır';

  @override
  String get promptSolidsToCombine =>
      'Birleştirilecek katıları seçin (bitince Enter)';

  @override
  String get promptSolidsToCutAway =>
      'Çıkarılacak katıları seçin (bitince Enter)';

  @override
  String get noteNeedsSolids => 'Yeterli sayıda katı seçilmedi.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dışarıda bırakılan: $countString. Sac parçalar, aynalanmış veya esnetilmiş parçalar ve diğer nesneler birleştirilemez.';
  }

  @override
  String get noteSeenFromEdge =>
      'Görünümü biraz döndürün: çizim düzlemi kenarından görünüyor';

  @override
  String get showAllLayers => 'Tüm katmanları göster';

  @override
  String get hideAllLayers => 'Tüm katmanları gizle';

  @override
  String get promptPartsToCutFrom =>
      'Kesilecek katıları veya bir sac parçayı seçin (bitince Enter)';

  @override
  String get noteSheetAlone =>
      'Sac parçalar tek tek kesilir. Diğer parçalar dışarıda bırakıldı.';

  @override
  String get commandScanAlign => 'Taramayı hizala';

  @override
  String get helpScanAlign => '3B taramayı düz, dik ve sıfırda konumlandır';

  @override
  String get promptScanLevel =>
      'Düzlenecek zemine veya başka bir yüzeye tıklayın ya da atlamak için Enter’a basın';

  @override
  String get promptScanSquare =>
      'X ve Y ile hizalanacak duvara veya yan yüzeye tıklayın ya da atlamak için Enter’a basın';

  @override
  String get promptScanZero =>
      'X 0, Y 0 noktasına konacak yere tıklayın ya da bitirmek için Enter’a basın';

  @override
  String get promptScanLooking => 'Zemin ve duvarlar aranıyor…';

  @override
  String get keywordAutomatic => 'Otomatik';

  @override
  String get noteNeedsScan => '3B görünümde bir 3B taramaya tıklayın';

  @override
  String get noteScanNotFlat => 'Orada düz bir yüzey bulunamadı';

  @override
  String get noteScanNotUpright => 'Bu yatay. Dik duran bir şeye tıklayın.';

  @override
  String measureGap(String length) {
    return 'Yüzeyler arası $length';
  }

  @override
  String get helpMove3d => 'Nesneleri yukarı ve aşağı dahil her yönde taşı';

  @override
  String get helpRotate3d =>
      'Nesneleri bir noktadan geçen eksen çevresinde döndür';

  @override
  String get helpRotateAxis =>
      'Nesneleri uzaydaki herhangi bir doğru çevresinde döndür';

  @override
  String get helpScale3d => 'Nesneleri uzaydaki bir noktaya göre ölçekle';

  @override
  String get helpMirror3d => 'Nesneleri herhangi bir düzlemde aynala';

  @override
  String get helpArray3d =>
      'Nesneleri satır, sütun ve kat halinde veya bir eksen çevresinde kopyala';

  @override
  String get promptAxisThrough => 'Eksen üzerinde bir nokta belirtin';

  @override
  String get promptAxisCurve => 'Bir çizgi, çember veya yay seçin';

  @override
  String get promptAxisDirection => 'Eksenin yönünü belirtin';

  @override
  String get promptAngleOrStart =>
      'Döndürme açısını veya başlangıç noktasını belirtin';

  @override
  String get promptPlaneFirst => 'Ayna düzleminde birinci noktayı belirtin';

  @override
  String get promptPlaneSecond => 'Ayna düzleminde ikinci noktayı belirtin';

  @override
  String get promptPlaneThird => 'Ayna düzleminde üçüncü noktayı belirtin';

  @override
  String get promptPlaneThrough => 'Düzlem üzerinde bir nokta belirtin';

  @override
  String get promptPlaneFacing => 'Düzlemin baktığı bir nokta belirtin';

  @override
  String get promptPlaneObject =>
      'Bir çember, yay, düz çoklu çizgi veya yüzey seçin';

  @override
  String get promptArrayType => 'Dizi türünü belirtin';

  @override
  String get promptArrayLevels => 'Kat sayısını girin <1>';

  @override
  String get promptArrayLevelGap => 'Katlar arası mesafeyi belirtin';

  @override
  String get promptArrayTurn => 'Kopyalar döndürülsün mü?';

  @override
  String get noteNoAxis => 'Bu nesnenin ekseni yok';

  @override
  String get noteNoPlane => 'Bu nesne düz değil';

  @override
  String get keywordXaxis => 'X ekseni';

  @override
  String get keywordYaxis => 'Y ekseni';

  @override
  String get keywordZaxis => 'Z ekseni';

  @override
  String get keywordFree => 'Serbest';

  @override
  String get keywordView => 'Görünüm';

  @override
  String get keywordPolar => 'Kutupsal';

  @override
  String get commandScanSlice => 'Taramayı kes';

  @override
  String get helpScanSlice => '3B taramayı çizgilere, yaylara ve dairelere kes';

  @override
  String get promptScanSlice =>
      'Kesilecek yükseklikte taramaya tıklayın veya yüksekliği yazın';

  @override
  String get promptScanSliceFrom =>
      'Dikey kesitin geçeceği bir noktaya tıklayın';

  @override
  String get promptScanSliceTo =>
      'Dikey kesit için ikinci bir noktaya tıklayın';

  @override
  String get promptScanThickness =>
      'Nokta katmanının kalınlığını yazın ya da otomatik için Enter’a basın';

  @override
  String get promptScanCutting => 'Çizgiler ve yaylar aranıyor…';

  @override
  String get keywordUpright => 'Dikey';

  @override
  String get keywordLevel => 'Yatay';

  @override
  String get keywordThickness => 'Kalınlık';

  @override
  String get noteScanNothingCut =>
      'Orada çizgi bulunamadı. Başka bir yükseklik veya yer deneyin.';

  @override
  String noteScanCut(int count) {
    return 'Scan slice katmanına $count dış hat çizildi';
  }

  @override
  String get noteSheetMetalSize =>
      'Sac metal parçalar ölçeklenmez: bunun yerine ölçülerini değiştirin';

  @override
  String get noteDimUnsure =>
      'Bu görünüşten bu noktalar arasındaki gerçek ölçü anlaşılamıyor, bu yüzden ölçü kırmızı bir soru işareti gösteriyor. Parçanın kenarlarında noktalar seçin veya parçayı tam karşıdan gösteren bir görünüş kullanın.';

  @override
  String get noteDimAtAngle =>
      'Bu görünüm eğik olduğundan ölçü paftadaki ölçüdür. Gerçek ölçü için iki noktayı da modelin kenarlarında seçin.';

  @override
  String get commandHelix => 'Helis';

  @override
  String get helpHelix => 'Boyunca yay veya diş süpürmek için bir helis çiz';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Üst yarıçapı belirtin <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Üst çapı belirtin <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Helisin yüksekliğini belirtin <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Tur sayısını belirtin <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Her turun yüksekliğini belirtin <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Bir helisin en fazla 500 turu olabilir.';

  @override
  String get keywordTurns => 'Tur sayısı';

  @override
  String get keywordPitch => 'Hatve';

  @override
  String get keywordLeftHand => 'Sol';

  @override
  String get keywordRightHand => 'Sağ';

  @override
  String get noteFitsRefuse =>
      'Oturtmalar buna izin vermiyor, hiçbir şey taşınmadı';

  @override
  String get noteFitsShort => 'Oturtmalar oraya kadar gitmesine izin vermedi';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Birlikte taşınan oturtulmuş parçalar: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Oturtmalarını kaybeden parçalar: $countString';
  }

  @override
  String get commandViewportSettings => 'Görünüm penceresi ayarları';

  @override
  String get helpVpset =>
      'Görünüm penceresinin adı, ölçeği, görünümü ve kilidi';

  @override
  String get promptViewportSetting => 'Ne değiştirilecek';

  @override
  String get promptViewportName => 'Görünüm penceresinin adı';

  @override
  String get promptViewportScale => 'Ölçek, örneğin 1:50';

  @override
  String get promptViewportView => 'Nereden bakılacak';

  @override
  String get noteViewportLocked =>
      'Görünüm penceresi kilitli. Ölçeğini veya görünümünü değiştirmek için kilidini açın.';

  @override
  String get keywordOn => 'Açık';

  @override
  String get keywordUnlock => 'Kilidi aç';

  @override
  String get viewCurrent => 'Geçerli 3B görünüm';

  @override
  String get viewTop => 'Üst';

  @override
  String get viewBottom => 'Alt';

  @override
  String get viewFront => 'Ön';

  @override
  String get viewBack => 'Arka';

  @override
  String get viewLeft => 'Sol';

  @override
  String get viewRight => 'Sağ';

  @override
  String get viewSouthwest => 'Güneybatı izometrik';

  @override
  String get viewSoutheast => 'Güneydoğu izometrik';

  @override
  String get viewNortheast => 'Kuzeydoğu izometrik';

  @override
  String get viewNorthwest => 'Kuzeybatı izometrik';

  @override
  String get commandViewBase => '2B görünüş';

  @override
  String get commandViewProj => 'İzdüşüm görünüşü';

  @override
  String get commandFlatshot => 'Düz çizgiler';

  @override
  String get helpViewBase =>
      '3B parçaları bir yandan, sonra yanındaki yanlardan çiz';

  @override
  String get helpViewProj => 'Bir 2B görünüşün yanındaki yanları çiz';

  @override
  String get helpFlatshot =>
      '3B parçaları şu an göründüğü gibi düz çizgilerle çiz';

  @override
  String get promptSelectParts =>
      '3B parçaları seçin veya tüm model için Enter tuşuna basın';

  @override
  String get promptViewSide => 'Bakılacak yanı seçin';

  @override
  String promptViewScale(String scale) {
    return 'Görünüşün ölçeğini belirtin, örneğin 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Bir 2B görünüş seçin';

  @override
  String get promptViewPosition => 'Görünüşün konumunu belirtin';

  @override
  String get promptProjectedView =>
      'Bir izdüşüm görünüşünün konumunu belirtin veya bitirmek için Enter tuşuna basın';

  @override
  String get noteNoParts => 'Çizilecek 3B parça yok';

  @override
  String get noteHiddenLinesOn => 'Gizli çizgiler gösterilecek';

  @override
  String get noteHiddenLinesOff => 'Gizli çizgiler gösterilmeyecek';

  @override
  String get noteTangentLinesOn => 'Teğet çizgiler gösterilecek';

  @override
  String get noteTangentLinesOff => 'Teğet çizgiler gösterilmeyecek';

  @override
  String noteNotAScale(String text) {
    return '$text bir ölçek değil';
  }

  @override
  String get keywordOrientation => 'Yön';

  @override
  String get keywordHidden => 'Gizli çizgiler';

  @override
  String get keywordTangent => 'Teğet çizgiler';

  @override
  String get keywordThirdAngle => 'Üçüncü açı';

  @override
  String get keywordFirstAngle => 'Birinci açı';

  @override
  String get keywordSwIso => 'Güneybatı izometrik';

  @override
  String get keywordSeIso => 'Güneydoğu izometrik';

  @override
  String get keywordNeIso => 'Kuzeydoğu izometrik';

  @override
  String get keywordNwIso => 'Kuzeybatı izometrik';

  @override
  String get promptExtrudeFrom =>
      'Bir nokta belirtin, sonra diğer ucun yana ne kadar kaydığını';

  @override
  String get promptExtrudeTo =>
      'Diğer ucun o noktadan nereye gittiğini belirtin';

  @override
  String get promptExtrudePath => 'İzlenecek eğimli bir çizgi veya eğri seçin';

  @override
  String get keywordPath => 'Yol';

  @override
  String get keywordSmooth => 'Yumuşak';

  @override
  String get keywordStraight => 'Düz';

  @override
  String get keywordNormal => 'Dik uçlar';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Yerleşimlerdeki $count ölçü artık modele uymuyor. Kırmızıyla işaretlendiler: uçlarını doğru yere sürükleyin.',
      one: 'Bir yerleşimdeki 1 ölçü artık modele uymuyor. Kırmızıyla işaretlendi: uçlarını doğru yere sürükleyin.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Kesit görünüşü';

  @override
  String get helpViewSection =>
      'Parçaları 2B görünüşteki bir çizgi boyunca kes';

  @override
  String get promptSectionStart => 'Kesme çizgisinin başlangıcını belirtin';

  @override
  String get promptSectionNext => 'Kesme çizgisinin sonraki noktasını belirtin';

  @override
  String get promptSectionMiddle =>
      'Kesmenin parçaların ortasında nerede bittiğini belirtin';

  @override
  String get promptSectionPosition => 'Kesit görünüşünün konumunu belirtin';

  @override
  String get keywordFullSection => 'Tam kesit';

  @override
  String get keywordHalfSection => 'Yarım kesit';

  @override
  String get keywordSteppedSection => 'Kademeli kesit';

  @override
  String get commandScanFit => 'Parçayı taramaya uydur';

  @override
  String get helpScanFit =>
      'Düzenlenebilir bir sac parçayı 3B taramasına uydur';

  @override
  String get commandScanCompare => 'Taramayı parçalarla karşılaştır';

  @override
  String get helpScanCompare =>
      'Bir 3B taramanın parçalardan ne kadar uzak olduğunu renkle göster';

  @override
  String get keywordRound => 'Yuvarla';

  @override
  String get keywordOtherside => 'Diğer taraf';

  @override
  String promptScanFit(String size) {
    return 'Taramaya bir sac parça uydurmak için Enter\'a basın, ölçüler $size değerine yuvarlanır';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Sac parçanın uydurulacağı taramaya tıklayın, ölçüler $size değerine yuvarlanır';
  }

  @override
  String get promptScanFitRound =>
      'Ölçülerin neye yuvarlanacağını yazın, ölçüldüğü gibi bırakmak için 0 yazın';

  @override
  String get promptScanFitThickness =>
      'Sacın kalınlığını yazın veya ölçmek için Enter\'a basın';

  @override
  String get promptScanFitting => 'Düz yüzler, bükümler ve delikler aranıyor…';

  @override
  String get promptScanComparing => 'Taramanın parçalara uzaklığı ölçülüyor…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Sac kalınlığı $thickness (ölçülen $measured), büküm: $bends, delik: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Sac kalınlığı $thickness, büküm: $bends, delik: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Taramanın yarısı parçaya $half içinde, %95\'i $most içinde';
  }

  @override
  String get noteScanUnproven =>
      'Gerçek taramalarda henüz kanıtlanmadı. Bir şey üretmeden önce ölçüleri gerçek parçada kontrol edin.';

  @override
  String get noteScanSideUnknown =>
      'Tarama malzemenin hangi tarafta olduğunu göstermiyor. Yanlışsa geri alın ve “Diğer taraf” seçeneğini kullanın.';

  @override
  String get noteScanOtherSideOn => 'Malzeme taramanın diğer tarafına konur';

  @override
  String get noteScanOtherSideOff => 'Malzeme taramanın olası tarafına konur';

  @override
  String noteScanLeftOut(int count) {
    return 'Birleştiren büküm bulunamadığı için dışarıda bırakılan düz parça: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Taramada doldurulan boşluk: $count. Hiçbirinin delik olmadığını kontrol edin.';
  }

  @override
  String get noteScanFewEdges =>
      'Sacın kenarları taramada neredeyse yok, bu yüzden dış hattı daha az kesin';

  @override
  String get noteScanOneSide =>
      'Taramada sacın yalnızca bir yüzü var, bu yüzden kalınlığı ölçülemiyor';

  @override
  String get noteScanNoSheet => 'Taramada düz sac bulunamadı';

  @override
  String get noteScanNoFit => 'Taramaya uyan bir sac parça yok';

  @override
  String get noteScanNoPart => 'Taramanın yakınında parça yok';

  @override
  String get scanLegendInside => 'İçeride';

  @override
  String get scanLegendOutside => 'Dışarıda';

  @override
  String get scanLegendFar => 'Gri, bir parçanın yakınında değil';

  @override
  String get commandViewEdit => 'Görünüşü düzenle';

  @override
  String get helpViewEdit => '2B görünüşlerin çizgilerini ve ölçeğini değiştir';

  @override
  String get promptSelectViews => '2B görünüşleri seçin';

  @override
  String get promptEditView =>
      'Neyin değişeceğini seçin veya bitirmek için Enter tuşuna basın';

  @override
  String get noteNoViews => 'Bunların arasında 3B parçaların 2B görünüşü yok';

  @override
  String get noteCenterLinesOn => 'Eksen çizgileri gösterilecek';

  @override
  String get noteCenterLinesOff => 'Eksen çizgileri gösterilmeyecek';

  @override
  String get keywordCenterLines => 'Eksen çizgileri';

  @override
  String get commandFourViews => 'Dört görünüş';

  @override
  String get helpVports =>
      'Yerleşimde modelin ön, üst, yan ve köşe görünüşleri';

  @override
  String promptFourViews(String projection) {
    return 'Dört görünüş için ilk köşe ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Modelde gösterilecek bir şey yok ya da görünüşler için yer yok.';

  @override
  String get commandAlignViewport => 'Görünüm pencerelerini hizala';

  @override
  String get helpVpalign =>
      'Bir görünüm penceresinin gösterdiğini başka biriyle hizala';

  @override
  String get promptAlignViewportTo => 'Hizalanacak görünüm penceresi';

  @override
  String get promptAlignViewport => 'Hizaya getirilecek görünüm penceresi';

  @override
  String get noteViewportsNotInLine =>
      'Bu iki görünüşün hizalanacak ortak bir yönü yok.';

  @override
  String get selectLayerObjects => 'Nesnelerini seç';

  @override
  String get zoomToLayer => 'Katmana yakınlaş';

  @override
  String noteNothingOnLayer(String layer) {
    return '$layer katmanında burada gösterilecek veya seçilecek bir şey yok.';
  }

  @override
  String get commandLayerCurrent => 'Katmanı geçerli yap';

  @override
  String get commandToCurrentLayer => 'Geçerli katmana taşı';

  @override
  String get commandThawLayers => 'Tüm katmanları çöz';

  @override
  String get commandTurnOnLayers => 'Tüm katmanları aç';

  @override
  String get promptLayerObject => 'Katmandaki bir nesneyi seçin';

  @override
  String noteCurrentLayer(String name) {
    return 'Geçerli katman: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Geçerli katman dondurulamaz';

  @override
  String get commandViewportLayers => 'Görünüm penceresi katmanları';

  @override
  String get helpVplayer =>
      'Katmanları yalnızca bir görünüm penceresinde gizle veya yeniden renklendir';

  @override
  String get promptViewportLayers =>
      'Katmandaki bir nesneye tıklayın veya katman adlarını yazın';

  @override
  String promptViewportLayer(String layers) {
    return 'Bu görünüm penceresinde $layers';
  }

  @override
  String get promptLayerColor =>
      'Renk numarası (1 - 255) veya kırmızı,yeşil,mavi';

  @override
  String noteNoSuchLayer(String name) {
    return '$name adlı bir katman yok';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name bir renk değil';
  }

  @override
  String get keywordReset => 'Sıfırla';

  @override
  String onlyInViewport(String viewport) {
    return 'Yalnızca $viewport';
  }

  @override
  String get colorInViewport => 'Bu görünüm penceresindeki renk';

  @override
  String get colorAsLayer => 'Katmanla aynı';

  @override
  String get undoRenameBlock => 'Bloğu yeniden adlandır';

  @override
  String get undoDeleteBlock => 'Bloğu sil';

  @override
  String get selectBlockCopies => 'Kopyalarını seç';

  @override
  String get zoomToBlockCopies => 'Kopyalarına yakınlaştır';

  @override
  String noteBlockNotHere(String name) {
    return '\"$name\" bloğunun burada gösterilecek veya seçilecek kopyası yok.';
  }

  @override
  String get commandViewDetail => 'Detay görünüşü';

  @override
  String get helpViewDetail =>
      '2B görünüşün bir bölümünü daha büyük ölçekte çiz';

  @override
  String get promptDetailCenter => 'Detayın merkezini belirtin';

  @override
  String get promptDetailRadius => 'Detayın yarıçapını belirtin';

  @override
  String get promptDetailPosition => 'Detay görünüşünün konumunu belirtin';

  @override
  String get commandViewBreak => 'Görünüşü kes';

  @override
  String get helpViewBreak => 'Uzun bir 2B görünüşün ortasını çıkar';

  @override
  String get promptBreakStart => 'Kesintinin başladığı yeri belirtin';

  @override
  String get promptBreakEnd => 'Kesintinin bittiği yeri belirtin';

  @override
  String get noteBreakTooShort => 'Kesinti bir şey çıkarmak için çok kısa';

  @override
  String get keywordRestoreView => 'Geri yükle';

  @override
  String get commandViewUpdate => 'Görünüşleri güncelle';

  @override
  String get helpViewUpdate =>
      'Parçalar değiştikten sonra 2B görünüşleri yeniden çiz';

  @override
  String get promptUpdateViews =>
      '2B görünüşleri seçin veya tümü için Enter tuşuna basın';

  @override
  String get noteViewsUpdated => 'Görünüşler güncel';

  @override
  String get noteViewsKept =>
      'Artık olmayan parçaların görünüşleri olduğu gibi bırakıldı. Diğerleri güncel.';

  @override
  String get commandRuledShell => 'Regle kabuk';

  @override
  String get helpRuledShell =>
      'Kanal gibi parçalar için sacı iki kontur arasında büker';

  @override
  String get keywordInside => 'İç';

  @override
  String get keywordOutside => 'Dış';

  @override
  String get promptRuledLower => 'Alt konturu seçin, kapalı veya açık';

  @override
  String get promptRuledUpper => 'Üst konturu seçin';

  @override
  String promptRuledHeight(String distance) {
    return 'Üst konturun alttakinin üzerindeki yüksekliğini belirtin <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Sac kalınlığını belirtin <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'İç büküm yarıçapını belirtin <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Bir daire, yay veya serbest eğri içermeyen bir çoklu çizgi seçin.';

  @override
  String get noteRuledMixed =>
      'İki kontur da kapalı ya da ikisi de açık olmalı.';

  @override
  String get commandXattach => 'Çizim iliştir';

  @override
  String get commandXref => 'Dış referans';

  @override
  String get helpXref => 'Bir dış referansı yeniden yükle, ayır veya bağla';

  @override
  String promptXrefPlace(String name) {
    return '$name için yer belirtin';
  }

  @override
  String get promptXrefName => 'Referansın adını girin';

  @override
  String promptXrefAction(String name) {
    return '$name ile ne yapılsın?';
  }

  @override
  String get noteNoXrefs => 'Bu çizim başka dosya göstermiyor.';

  @override
  String noteXrefNotRead(String name) {
    return '$name dosyası okunmadı.';
  }

  @override
  String get keywordReload => 'Yeniden yükle';

  @override
  String get keywordDetach => 'Ayır';

  @override
  String get keywordBind => 'Bağla';

  @override
  String get noteSheetJoinAlone =>
      'Katılar bir seferde tek bir sac parçaya birleştirilir. Diğer parçalar dışarıda bırakıldı.';

  @override
  String get commandPull => 'İtme ve çekme';

  @override
  String get helpPull => 'Bir katının düz yüzünü dışarı çeker veya içeri iter';

  @override
  String get promptPullFace => 'Bir katının düz yüzünü seçin';

  @override
  String get promptPullDistance =>
      'Yüzün ne kadar dışarı çekileceğini belirtin; içeri itmek için sıfırın altında';

  @override
  String get notePullFlat => 'Yalnızca katıların düz yüzleri çekilebilir.';

  @override
  String get notePullSheet =>
      'Sac parçaların yüzleri çekilemez. Bunun yerine kenar uzunluklarını değiştirin.';

  @override
  String get notePullLinked =>
      'Bu parça başka bir dosyaya ait. Orada değiştirin.';

  @override
  String get notePullNone => 'Bu noktada katı yok.';

  @override
  String get commandCutView => 'Keserek göster';

  @override
  String get helpCutView => 'İçini görmek için 3D görünümü bir düzlemle keser';

  @override
  String get promptCutFace =>
      'Boyunca kesmek için bir yüze, ortasından kesmek için bir deliğin içine tıklayın';

  @override
  String get promptCutAt => 'Kesilecek yeri tıklayın veya yazın';

  @override
  String get noteCutNothing => '3D’de kesilecek bir şey yok.';

  @override
  String get keywordFlip => 'Ters çevir';

  @override
  String get commandShell => 'İçini boşalt';

  @override
  String get helpShell =>
      'Bazı yüzleri açık bırakarak bir katının içini boşaltır';

  @override
  String get promptShellFaces => 'Bir katının açık kalacak yüzlerine tıklayın';

  @override
  String promptShellWall(String thickness) {
    return 'Açık kalacak başka yüzlere tıklayın veya duvar kalınlığını yazın; dışarıdaki duvarlar için sıfırın altında <$thickness>';
  }

  @override
  String get noteShellOther => 'Tüm yüzler aynı katıda olmalı.';

  @override
  String get noteShellSheet => 'Sac parçaların içi boşaltılamaz.';

  @override
  String get keywordClosed => 'Kapalı';

  @override
  String get commandMaterial => 'Malzeme';

  @override
  String get helpMaterial =>
      'Parçaların neden yapıldığını belirt, görünüm ve ağırlık için';

  @override
  String get promptMaterialParts => 'Parçaları seçin';

  @override
  String promptMaterialNow(String material) {
    return 'Malzeme seçin, şu an $material';
  }

  @override
  String get promptMaterial => 'Malzeme seçin';

  @override
  String get promptMaterialName => 'Malzemenin adını yazın';

  @override
  String promptMaterialDensity(String density) {
    return 'Yoğunluğunu g/cm³ olarak yazın <$density>';
  }

  @override
  String get promptMaterialFinish => 'Yüzeyin parlaklığını seçin';

  @override
  String get noteMaterialNone =>
      'Bunların hiçbiri malzemesi olabilen bir parça değil.';

  @override
  String get noteMaterialDensity => 'Yoğunluk sıfırdan büyük olmalıdır.';

  @override
  String noteMaterialMass(String mass) {
    return 'Ağırlık: $mass kg';
  }

  @override
  String get keywordOther => 'Diğer';

  @override
  String get keywordNone => 'Yok';

  @override
  String get keywordFinish => 'Yüzey';

  @override
  String get materialSteel => 'Çelik';

  @override
  String get materialStainless => 'Paslanmaz çelik';

  @override
  String get materialGalvanized => 'Galvanizli çelik';

  @override
  String get materialPainted => 'Boyalı çelik';

  @override
  String get materialAluminum => 'Alüminyum';

  @override
  String get materialBrass => 'Pirinç';

  @override
  String get materialCopper => 'Bakır';

  @override
  String get materialPlastic => 'Plastik';

  @override
  String get materialRubber => 'Kauçuk';

  @override
  String get materialWood => 'Ahşap';

  @override
  String get finishPlain => 'Sade';

  @override
  String get finishMatte => 'Mat';

  @override
  String get finishGlossy => 'Parlak';

  @override
  String get finishBrushed => 'Fırçalanmış';

  @override
  String get finishPolished => 'Cilalı';

  @override
  String get commandLight => 'Işık';

  @override
  String get helpLight => '3B görünümde ışığın nereden geldiğini seç';

  @override
  String get promptLight => 'Işığın geldiği yeri tıklayın';

  @override
  String promptLightSide(String angle) {
    return 'Ne kadar sağdan geldiğini derece olarak yazın, sol için sıfırın altında <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Plandaki yönünü X’ten derece olarak yazın <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Ne kadar yukarıdan geldiğini derece olarak yazın <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Parlaklığını yüzde olarak yazın <$percent>';
  }

  @override
  String get noteLightNoView => 'Önce çizimi 3B döndürün.';

  @override
  String get noteLightBrightness =>
      'Parlaklık yüzde 20 ile 300 arasında olmalıdır.';

  @override
  String get keywordBrightness => 'Parlaklık';

  @override
  String get keywordViewer => 'İzleyici';

  @override
  String get keywordModel => 'Model';
}
