// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class DartCadViewerLocalizationsId extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get cancel => 'Batal';

  @override
  String get create => 'Buat';

  @override
  String get clear => 'Hapus';

  @override
  String get layersTitle => 'Lapisan';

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
  String get newLayer => 'Lapisan baru';

  @override
  String get layersShowAll => 'Semua';

  @override
  String get layersShowNone => 'Tidak ada';

  @override
  String get layersFilterHint => 'Saring lapisan';

  @override
  String get noLayers => 'Tidak ada lapisan';

  @override
  String get noLayersMatch => 'Tidak ada lapisan yang cocok';

  @override
  String get layerNameLabel => 'Nama';

  @override
  String get layerNameEmpty => 'Masukkan nama';

  @override
  String get layerNameTaken => 'Lapisan dengan nama itu sudah ada';

  @override
  String get currentLayerTooltip => 'Lapisan aktif: objek baru masuk ke sini';

  @override
  String get lockedLayerTooltip => 'Terkunci: tidak dapat dipilih';

  @override
  String get showOnlyThisLayer => 'Tampilkan hanya lapisan ini';

  @override
  String get makeLayerCurrent => 'Jadikan aktif';

  @override
  String get lockLayer => 'Kunci';

  @override
  String get unlockLayer => 'Buka kunci';

  @override
  String get layerColor => 'Warna';

  @override
  String get layerOptions => 'Opsi lapisan';

  @override
  String get undoLayerColor => 'Warna lapisan';

  @override
  String get undoLockLayer => 'Kunci lapisan';

  @override
  String get undoUnlockLayer => 'Buka kunci lapisan';

  @override
  String get freezeLayer => 'Bekukan';

  @override
  String get thawLayer => 'Cairkan';

  @override
  String get renameLayer => 'Ganti nama';

  @override
  String get deleteLayer => 'Hapus';

  @override
  String get deleteLayerBlocked =>
      'Lapisan 0, lapisan aktif, dan lapisan yang digunakan tidak dapat dihapus';

  @override
  String get frozenLayerTooltip =>
      'Dibekukan: tersembunyi, beserta blok yang ditempatkan di atasnya';

  @override
  String get undoFreezeLayer => 'Bekukan lapisan';

  @override
  String get undoThawLayer => 'Cairkan lapisan';

  @override
  String get undoRenameLayer => 'Ganti nama lapisan';

  @override
  String get undoDeleteLayer => 'Hapus lapisan';

  @override
  String get undoLayerVisibility => 'Visibilitas lapisan';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'Merah';

  @override
  String get colorYellow => 'Kuning';

  @override
  String get colorGreen => 'Hijau';

  @override
  String get colorCyan => 'Sian';

  @override
  String get colorBlue => 'Biru';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Putih';

  @override
  String get colorGray => 'Abu-abu';

  @override
  String get colorLightGray => 'Abu-abu muda';

  @override
  String get linetypeContinuous => 'Kontinu';

  @override
  String get lineweightDefault => 'Bawaan';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Blok: $name';
  }

  @override
  String get formatUnknown => 'Tidak diketahui';

  @override
  String get osnapEndpoint => 'Titik ujung';

  @override
  String get osnapMidpoint => 'Titik tengah';

  @override
  String get osnapCenter => 'Pusat';

  @override
  String get osnapQuadrant => 'Kuadran';

  @override
  String get osnapNode => 'Node';

  @override
  String get osnapInsertion => 'Penyisipan';

  @override
  String get osnapIntersection => 'Perpotongan';

  @override
  String get osnapPerpendicular => 'Tegak lurus';

  @override
  String get osnapNearest => 'Terdekat';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Garis';

  @override
  String get entityPoint => 'Titik';

  @override
  String get entityCircle => 'Lingkaran';

  @override
  String get entityArc => 'Busur';

  @override
  String get entityEllipse => 'Elips';

  @override
  String get entityPolyline => 'Polilini';

  @override
  String get entity3dPolyline => 'Polilini 3D';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => 'Muka 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Teks';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Dimensi';

  @override
  String get entityBlockReference => 'Referensi Blok';

  @override
  String get entityViewport => 'Viewport';

  @override
  String get entityHatch => 'Arsiran';

  @override
  String get entityLeader => 'Garis penunjuk';

  @override
  String get entityImage => 'Gambar';

  @override
  String get entityWipeout => 'Penutup';

  @override
  String get entityMultiline => 'Multigaris';

  @override
  String get entityConstructionLine => 'Garis konstruksi';

  @override
  String get entityRay => 'Sinar';

  @override
  String get entityTolerance => 'Toleransi';

  @override
  String get entityAttributeDefinition => 'Definisi Atribut';

  @override
  String get commandLine => 'Garis';

  @override
  String get commandPolyline => 'Polilini';

  @override
  String get commandCircle => 'Lingkaran';

  @override
  String get commandArc => 'Busur';

  @override
  String get commandRectangle => 'Persegi panjang';

  @override
  String get commandText => 'Teks';

  @override
  String get commandAttribute => 'Atribut';

  @override
  String get commandBlock => 'Blok';

  @override
  String get commandInsert => 'Sisipkan blok';

  @override
  String get commandEditBlock => 'Edit blok';

  @override
  String get commandUpdateAttributes => 'Perbarui atribut';

  @override
  String get commandPoint => 'Titik';

  @override
  String get commandPolygon => 'Poligon';

  @override
  String get commandDimension => 'Dimensi';

  @override
  String get commandHatch => 'Arsir';

  @override
  String get commandMove => 'Pindah';

  @override
  String get commandCut => 'Potong';

  @override
  String get commandCopyBase => 'Salin dengan titik dasar';

  @override
  String get commandPaste => 'Tempel';

  @override
  String get commandPasteOriginal => 'Tempel ke koordinat asli';

  @override
  String get keywordOriginal => 'Asli';

  @override
  String get noteClipboardEmpty => 'Belum ada yang disalin';

  @override
  String get helpCopyclip => 'Salin objek ke papan klip';

  @override
  String get helpCutclip => 'Pindahkan objek ke papan klip';

  @override
  String get helpCopybase => 'Salin objek ke papan klip dengan titik dasar';

  @override
  String get helpPasteclip => 'Tempel yang disalin di penunjuk';

  @override
  String get helpPasteorig => 'Tempel yang disalin di tempat asalnya';

  @override
  String get commandCopy => 'Salin';

  @override
  String get commandRotate => 'Putar';

  @override
  String get commandScale => 'Skala';

  @override
  String get commandMirror => 'Cermin';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Regang';

  @override
  String get commandTrim => 'Pangkas';

  @override
  String get commandExtend => 'Perpanjang';

  @override
  String get commandFillet => 'Fillet';

  @override
  String get commandChamfer => 'Chamfer';

  @override
  String get commandBreak => 'Putus';

  @override
  String get commandArray => 'Larik';

  @override
  String get commandJoin => 'Gabung';

  @override
  String get commandExplode => 'Pecah';

  @override
  String get commandMatchProperties => 'Samakan properti';

  @override
  String get commandErase => 'Hapus';

  @override
  String get helpLine => 'Gambar segmen garis';

  @override
  String get helpPline => 'Gambar polilini';

  @override
  String get helpCircle => 'Lingkaran dengan pusat dan jari-jari';

  @override
  String get helpArc => 'Busur melalui tiga titik';

  @override
  String get helpRectang => 'Persegi panjang dengan dua sudut';

  @override
  String get helpEllipse => 'Elips menurut sumbunya';

  @override
  String get helpPolygon => 'Poligon beraturan menurut pusat atau sisi';

  @override
  String get helpText => 'Teks satu baris';

  @override
  String get helpMtext => 'Teks beberapa baris yang dibungkus dalam kotak';

  @override
  String get helpPoint => 'Titik';

  @override
  String get helpAttdef =>
      'Teks yang nilainya berbeda di setiap referensi blok';

  @override
  String get helpBlock => 'Buat blok dari objek untuk disisipkan berulang kali';

  @override
  String get helpInsert => 'Sisipkan blok';

  @override
  String get helpBedit => 'Ubah blok di semua tempat ia dipakai';

  @override
  String get helpBclose => 'Keluar dari blok yang sedang diedit';

  @override
  String get helpAttsync =>
      'Beri blok yang ditempatkan atribut terbaru dari bloknya';

  @override
  String get helpDimlinear => 'Dimensi horizontal atau vertikal';

  @override
  String get helpDimaligned => 'Dimensi sejajar dua titik';

  @override
  String get helpHatch => 'Isi area atau objek tertutup';

  @override
  String get helpStretch => 'Regangkan titik di dalam jendela silang';

  @override
  String get helpMatchprop => 'Salin properti dari satu objek ke objek lain';

  @override
  String get helpJoin => 'Gabungkan garis, busur, dan polilini yang tersambung';

  @override
  String get helpMove => 'Pindahkan objek';

  @override
  String get helpCopy => 'Salin objek';

  @override
  String get helpRotate => 'Putar objek';

  @override
  String get helpScale => 'Skalakan objek';

  @override
  String get helpMirror => 'Cerminkan objek';

  @override
  String get helpOffset => 'Offset garis, lingkaran, busur, dan polilini';

  @override
  String get helpTrim => 'Pangkas objek pada perpotongannya';

  @override
  String get helpExtend =>
      'Perpanjang garis, busur, dan polilini ke batas terdekat';

  @override
  String get helpFillet =>
      'Bulatkan atau siku sudut antara garis, busur, lingkaran, atau segmen polilini';

  @override
  String get helpChamfer => 'Serongkan sudut antara dua garis';

  @override
  String get helpBreak => 'Hapus sebagian objek atau pisahkan';

  @override
  String get helpExplode => 'Pecah blok dan polilini menjadi bagian-bagiannya';

  @override
  String get helpArray => 'Salin objek dalam baris dan kolom';

  @override
  String get helpArraypolar => 'Salin objek mengelilingi pusat';

  @override
  String get helpErase => 'Hapus objek';

  @override
  String get helpUndo => 'Urungkan perubahan terakhir';

  @override
  String get helpRedo => 'Ulangi';

  @override
  String get helpZoom => 'Zoom ke batas gambar atau jendela';

  @override
  String get helpDist => 'Ukur jarak';

  @override
  String get promptFirstPoint => 'Tentukan titik pertama';

  @override
  String get promptNextPoint => 'Tentukan titik berikutnya';

  @override
  String get promptStartPoint => 'Tentukan titik awal';

  @override
  String get promptCenterPoint => 'Tentukan titik pusat';

  @override
  String get promptRadius =>
      'Tentukan jari-jari (ketik nilai atau pilih titik)';

  @override
  String get promptArcStart => 'Tentukan titik awal busur';

  @override
  String get promptArcSecond => 'Tentukan titik kedua busur';

  @override
  String get promptArcEnd => 'Tentukan titik akhir busur';

  @override
  String get promptFirstCorner => 'Tentukan sudut pertama';

  @override
  String get promptOtherCorner => 'Tentukan sudut lainnya (atau @lebar,tinggi)';

  @override
  String get promptEllipseAxisStart => 'Tentukan titik ujung sumbu';

  @override
  String get promptEllipseAxisEnd => 'Tentukan titik ujung sumbu lainnya';

  @override
  String get promptEllipseCenter => 'Tentukan pusat elips';

  @override
  String get promptEllipseOther => 'Tentukan jarak ke sumbu lainnya';

  @override
  String promptPolygonSides(String count) {
    return 'Masukkan jumlah sisi <$count>';
  }

  @override
  String get promptPolygonCenter => 'Tentukan pusat poligon';

  @override
  String get promptPolygonFit =>
      'Di dalam lingkaran atau di luar lingkaran? <Di dalam>';

  @override
  String get promptPolygonEdgeStart => 'Tentukan titik ujung pertama sisi';

  @override
  String get promptPolygonEdgeEnd => 'Tentukan titik ujung kedua sisi';

  @override
  String get promptPoint => 'Tentukan titik';

  @override
  String get promptTextStart => 'Tentukan titik awal teks';

  @override
  String promptTextHeight(String height) {
    return 'Tentukan tinggi <$height>';
  }

  @override
  String get promptTextRotation => 'Tentukan sudut rotasi teks <0>';

  @override
  String promptTextStyle(String name) {
    return 'Masukkan nama gaya teks <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Tidak ada gaya teks bernama $name';
  }

  @override
  String get promptEnterText => 'Masukkan teks';

  @override
  String get promptAttributeTag =>
      'Masukkan tag atribut (namanya, tanpa spasi)';

  @override
  String get promptAttributeQuestion =>
      'Masukkan pertanyaan saat blok disisipkan, atau tekan Enter jika tidak ada';

  @override
  String get promptAttributeDefault =>
      'Masukkan nilai default, atau tekan Enter jika tidak ada';

  @override
  String get promptBlockName => 'Masukkan nama untuk blok';

  @override
  String promptRedefineBlock(String name) {
    return 'Blok \"$name\" sudah ada. Ganti di semua tempat? <Tidak>';
  }

  @override
  String get promptInsertName => 'Masukkan nama blok yang akan disisipkan';

  @override
  String get promptEditBlock => 'Masukkan nama blok yang akan diedit';

  @override
  String get promptSyncBlock =>
      'Masukkan nama blok yang referensinya akan diperbarui';

  @override
  String get promptInsertionPoint => 'Tentukan titik penyisipan';

  @override
  String get promptMtextCorner => 'Tentukan sudut seberang (atau ketik lebar)';

  @override
  String get promptMtextNext =>
      'Masukkan baris berikutnya (Enter untuk selesai)';

  @override
  String get promptSelectObjects => 'Pilih objek';

  @override
  String get promptBasePoint => 'Tentukan titik dasar';

  @override
  String get promptSecondPoint => 'Tentukan titik kedua';

  @override
  String get promptSecondPointOrEnter =>
      'Tentukan titik kedua (Enter untuk selesai)';

  @override
  String get promptRotationAngle => 'Tentukan sudut rotasi';

  @override
  String get promptScaleFactor => 'Tentukan faktor skala';

  @override
  String get promptMirrorFirst => 'Tentukan titik pertama garis cermin';

  @override
  String get promptMirrorSecond => 'Tentukan titik kedua garis cermin';

  @override
  String get promptEraseSource => 'Hapus objek sumber? <Tidak>';

  @override
  String get promptOffsetDistance => 'Tentukan jarak offset';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Tentukan jarak offset <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Pilih objek untuk di-offset (Enter untuk selesai)';

  @override
  String get promptOffsetSide => 'Tentukan titik di sisi offset';

  @override
  String get promptTrimSelect =>
      'Pilih objek untuk dipangkas (Enter untuk selesai)';

  @override
  String get promptExtendSelect =>
      'Pilih objek untuk diperpanjang (Enter untuk selesai)';

  @override
  String promptFilletRadius(String radius) {
    return 'Tentukan jari-jari fillet <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Pilih objek pertama (jari-jari $radius)';
  }

  @override
  String get promptFilletSecond => 'Pilih objek kedua';

  @override
  String get promptChamferSecond => 'Pilih garis kedua';

  @override
  String promptChamferDistance1(String distance) {
    return 'Tentukan jarak chamfer pertama <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Tentukan jarak chamfer kedua <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Pilih garis pertama (jarak $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Pilih objek untuk diputus';

  @override
  String get promptBreakFirst => 'Tentukan titik putus pertama';

  @override
  String get promptBreakSecond =>
      'Tentukan titik putus kedua (@ memisahkan tanpa celah)';

  @override
  String get promptArrayRows => 'Masukkan jumlah baris <1>';

  @override
  String get promptArrayColumns => 'Masukkan jumlah kolom <4>';

  @override
  String get promptArrayRowGap => 'Tentukan jarak antarbaris';

  @override
  String get promptArrayColumnGap => 'Tentukan jarak antarkolom';

  @override
  String get promptPolarCenter => 'Tentukan titik pusat larik';

  @override
  String get promptPolarCount => 'Masukkan jumlah item <6>';

  @override
  String get promptPolarAngle => 'Tentukan sudut yang diisi <360>';

  @override
  String get promptDimFirst => 'Tentukan pangkal garis bantu pertama';

  @override
  String get promptDimSecond => 'Tentukan pangkal garis bantu kedua';

  @override
  String get promptDimLocation => 'Tentukan letak garis dimensi';

  @override
  String promptHatchPick(String pattern) {
    return 'Klik di dalam area untuk diarsir ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Pilih batas tertutup, Enter untuk mengarsir ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Tentukan sudut pertama jendela silang';

  @override
  String get promptStretchOpposite => 'Tentukan sudut seberang';

  @override
  String get promptMatchSource => 'Pilih objek sumber';

  @override
  String get promptMatchDestination =>
      'Pilih objek tujuan (Enter untuk selesai)';

  @override
  String get keywordClose => 'Tutup';

  @override
  String get keywordUndo => 'Urungkan';

  @override
  String get keywordYes => 'Ya';

  @override
  String get keywordNo => 'Tidak';

  @override
  String get keywordRadius => 'Jari-jari';

  @override
  String get keywordCenter => 'Pusat';

  @override
  String get keywordEdge => 'Sisi';

  @override
  String get keywordInscribed => 'Di dalam';

  @override
  String get keywordCircumscribed => 'Di luar';

  @override
  String get keywordHeight => 'Tinggi';

  @override
  String get keywordDistance => 'Jarak';

  @override
  String get keywordFirst => 'Titik pertama';

  @override
  String get keywordSolid => 'Solid';

  @override
  String get keywordLines => 'Garis';

  @override
  String get keywordCross => 'Silang';

  @override
  String get noteOffsetNothing =>
      'Tidak ada yang tersisa dari objek pada jarak itu.';

  @override
  String get noteNoBoundary => 'Tidak ada batas ke arah itu.';

  @override
  String get noteNoCuttingEdge => 'Objek tidak memotong tepi pemotong.';

  @override
  String get noteFilletUnsupported =>
      'FILLET berlaku untuk garis, busur, lingkaran, dan polilini 2D.';

  @override
  String get noteFilletFailed =>
      'Fillet dengan jari-jari itu tidak muat di sana.';

  @override
  String get noteChamferFailed =>
      'Garis sejajar atau terlalu pendek untuk jarak itu.';

  @override
  String get noteBreakUnsupported =>
      'BREAK berlaku untuk garis, busur, lingkaran, elips, dan polyline.';

  @override
  String get noteBreakFailed =>
      'Tidak ada yang dapat diputus di antara titik-titik itu.';

  @override
  String get noteNothingExplodes =>
      'Tidak ada yang dapat dipecah dalam pilihan.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objek tidak dapat dipecah.',
      one: '1 objek tidak dapat dipecah.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Objek yang dipilih tidak mengelilingi area tertutup.';

  @override
  String get noteHatchNoArea => 'Tidak ada area tertutup di sekitar titik itu.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ada $countString celah pada batas, yang terlebar $size di $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Tidak ada yang tersambung ujung ke ujung dalam pilihan.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objek digabung menjadi polilini.',
      one: '1 objek digabung menjadi polilini.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Nama itu tidak bisa dipakai untuk blok.';

  @override
  String noteBlockInItself(String name) {
    return 'Blok \"$name\" tidak dapat memuat dirinya sendiri.';
  }

  @override
  String get noteNoBlocks =>
      'Gambar ini tidak memiliki blok. Buat dengan BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Tidak ada blok \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString referensi blok diperbarui.',
      zero: 'Tidak ada yang perlu diperbarui.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Perintah: $name';
  }

  @override
  String get historyCancel => '*Batal*';

  @override
  String historyUndid(String label) {
    return 'Diurungkan: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Perintah tidak dikenal \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Masukan tidak valid \"$input\".';
  }

  @override
  String get undoEdit => 'Edit';

  @override
  String get undoAdd => 'Tambah';

  @override
  String get undoProperties => 'Properti';

  @override
  String get undoGripEdit => 'Edit grip';

  @override
  String get promptAreaObject => 'Pilih objek tertutup';

  @override
  String get keywordObject => 'Objek';

  @override
  String noteArea(String area, String perimeter) {
    return 'Luas $area, keliling $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Luas total $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Objek itu tidak tertutup, jadi tidak memiliki luas.';

  @override
  String get helpArea => 'Ukur luas dan kelilingnya';

  @override
  String get helpFind => 'Cari teks dalam gambar';

  @override
  String get findHint => 'Cari teks';

  @override
  String get findNoMatches => 'Tidak ada hasil';

  @override
  String get findPrevious => 'Hasil sebelumnya (Shift+Enter)';

  @override
  String get findNext => 'Hasil berikutnya (Enter)';

  @override
  String get findClose => 'Tutup (Esc)';

  @override
  String get keywordAngle => 'Sudut';

  @override
  String get keywordDiameter => 'Diameter';

  @override
  String get keywordDirection => 'Arah';

  @override
  String get keywordHalfwidth => 'Setengah lebar';

  @override
  String get keywordLength => 'Panjang';

  @override
  String get keywordPoints => 'Titik';

  @override
  String get keywordReference => 'Referensi';

  @override
  String get keywordSecond => 'Titik kedua';

  @override
  String get keywordWidth => 'Lebar';

  @override
  String get promptCircleFirst => 'Tentukan titik pertama pada lingkaran';

  @override
  String get promptCircleSecond => 'Tentukan titik kedua pada lingkaran';

  @override
  String get promptCircleThird => 'Tentukan titik ketiga pada lingkaran';

  @override
  String get promptDiameter =>
      'Tentukan diameter (ketik nilai atau pilih titik)';

  @override
  String get promptDiameterFirst => 'Tentukan titik ujung pertama diameter';

  @override
  String get promptDiameterSecond => 'Tentukan titik ujung kedua diameter';

  @override
  String promptWidthStart(String width) {
    return 'Tentukan lebar awal <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Tentukan lebar akhir <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Tentukan setengah lebar awal <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Tentukan setengah lebar akhir <$width>';
  }

  @override
  String get promptSegmentLength => 'Tentukan panjang segmen';

  @override
  String get promptArcAngle => 'Tentukan sudut busur';

  @override
  String get promptArcRadius => 'Tentukan jari-jari busur';

  @override
  String get promptArcDirection => 'Tentukan arah awal busur';

  @override
  String get promptChordLength => 'Tentukan panjang tali busur';

  @override
  String get promptChordDirection => 'Tentukan arah tali busur';

  @override
  String get promptReferenceAngle => 'Tentukan sudut referensi <0>';

  @override
  String get promptReferenceLength => 'Tentukan panjang referensi <1>';

  @override
  String get promptNewAngle => 'Tentukan sudut baru';

  @override
  String get promptNewLength => 'Tentukan panjang baru';

  @override
  String notePolylineWidth(String width) {
    return 'Lebar garis saat ini $width';
  }

  @override
  String get keywordAll => 'Semua';

  @override
  String get keywordLast => 'Terakhir';

  @override
  String get keywordPrevious => 'Sebelumnya';

  @override
  String get keywordExtents => 'Batas';

  @override
  String get promptZoom => 'Seret kotak, atau ketik skala seperti 2x';

  @override
  String get keywordFence => 'Pagar';

  @override
  String get keywordBase => 'Dasar';

  @override
  String get keywordExit => 'Keluar';

  @override
  String get promptStretchPoint => 'Tentukan titik regang';

  @override
  String get promptRemoveObjects =>
      'Pilih objek yang akan dikeluarkan dari pilihan';

  @override
  String get commandLengthen => 'Panjangkan';

  @override
  String get commandDivide => 'Bagi';

  @override
  String get commandMeasure => 'Ukur';

  @override
  String get commandAlign => 'Sejajarkan';

  @override
  String get helpLengthen => 'Ubah panjang garis, busur, dan polyline';

  @override
  String get helpDivide =>
      'Letakkan titik di antara bagian yang sama panjang dari objek';

  @override
  String get helpMeasure => 'Letakkan titik berjarak sama di sepanjang objek';

  @override
  String get helpAlign => 'Pindahkan dan putar objek agar sejajar dengan titik';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dinamis';

  @override
  String get keywordPercent => 'Persen';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Pilih cara mengubah panjang, atau pilih objek untuk melihatnya';

  @override
  String get promptLengthenSelect =>
      'Pilih objek yang diubah (Enter untuk selesai)';

  @override
  String get promptLengthenEnd => 'Tentukan titik ujung baru';

  @override
  String get promptLengthenDelta => 'Masukkan perubahan panjang';

  @override
  String get promptLengthenDeltaAngle => 'Masukkan perubahan sudut';

  @override
  String get promptLengthenPercent => 'Masukkan persentase panjang saat ini';

  @override
  String get promptLengthenTotal => 'Masukkan panjang total';

  @override
  String get promptLengthenTotalAngle => 'Masukkan sudut total';

  @override
  String noteLength(String length) {
    return 'Panjang $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Panjang $length, sudut busur $angle';
  }

  @override
  String get noteLengthenFailed => 'Objek tidak dapat dibuat sepanjang itu';

  @override
  String get noteLengthenUnsupported =>
      'Hanya garis, busur, dan polyline terbuka yang dapat dipanjangkan';

  @override
  String get noteLengthenArcsOnly =>
      'Hanya busur yang dapat dipanjangkan menurut sudut';

  @override
  String get promptDivideSelect => 'Pilih objek yang dibagi';

  @override
  String get promptDivideCount => 'Masukkan jumlah segmen';

  @override
  String get promptMeasureSelect => 'Pilih objek yang diukur';

  @override
  String get promptMeasureStep => 'Masukkan panjang segmen';

  @override
  String get noteDivideUnsupported =>
      'Titik tidak dapat diletakkan di sepanjang objek itu';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Titik ditambahkan: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Tentukan titik asal pertama';

  @override
  String get promptAlignTo1 => 'Tentukan titik tujuan pertama';

  @override
  String get promptAlignFrom2 =>
      'Tentukan titik asal kedua (Enter untuk hanya memindahkan)';

  @override
  String get promptAlignTo2 => 'Tentukan titik tujuan kedua';

  @override
  String get promptAlignFrom3 =>
      'Tentukan titik asal ketiga (Enter untuk melanjutkan)';

  @override
  String get promptAlignTo3 => 'Tentukan titik tujuan ketiga';

  @override
  String get promptAlignScale =>
      'Skalakan objek ke titik penyejajaran? <Tidak>';

  @override
  String get helpMview => 'Tampilkan model pada layout, dalam viewport';

  @override
  String get keywordFit => 'Paskan';

  @override
  String get noteViewportOnLayout =>
      'Viewport ditempatkan pada layout. Buka layout terlebih dahulu.';

  @override
  String get commandSelectSimilar => 'Pilih yang serupa';

  @override
  String get commandIsolateObjects => 'Isolasi objek';

  @override
  String get commandHideObjects => 'Sembunyikan objek';

  @override
  String get commandShowHidden => 'Tampilkan objek tersembunyi';

  @override
  String get helpSelectSimilar => 'Pilih objek yang serupa dengan yang dipilih';

  @override
  String get helpIsolateObjects =>
      'Sembunyikan semua kecuali objek yang dipilih';

  @override
  String get helpLayiso => 'Tampilkan hanya layer objek yang dipilih';

  @override
  String get helpLayuniso =>
      'Kembalikan layer yang disembunyikan atau dikunci LAYISO';

  @override
  String get helpLayoff => 'Matikan layer objek yang dipilih';

  @override
  String get keywordSettings => 'Pengaturan';

  @override
  String get keywordOff => 'Mati';

  @override
  String promptSimilarBy(String properties) {
    return 'Jenis sama dan: $properties';
  }

  @override
  String get promptLayisoOthers => 'Layer lain';

  @override
  String get noteNothingHidden => 'Tidak ada objek tersembunyi';

  @override
  String get noteNoIsolatedLayers => 'Tidak ada layer untuk dikembalikan';

  @override
  String get keywordLayer => 'Lapisan';

  @override
  String get keywordColor => 'Warna';

  @override
  String get keywordLinetype => 'Jenis garis';

  @override
  String get keywordLineweight => 'Ketebalan garis';

  @override
  String get keywordName => 'Nama';

  @override
  String get keywordLock => 'Kunci';

  @override
  String get commandDonut => 'Donat';

  @override
  String get helpSpline => 'Kurva mulus melalui titik';

  @override
  String get helpXline => 'Garis konstruksi tanpa ujung';

  @override
  String get helpRay => 'Garis yang mulai di satu titik dan tidak berakhir';

  @override
  String get helpDonut => 'Cincin atau cakram terisi';

  @override
  String get helpList => 'Tampilkan layer, posisi, dan ukuran objek';

  @override
  String get helpId => 'Tampilkan koordinat titik';

  @override
  String get helpCal => 'Menghitung sebuah perhitungan';

  @override
  String get promptExpression => 'Ketik perhitungan';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertikal';

  @override
  String get keywordBisect => 'Garis bagi';

  @override
  String get keywordThrough => 'Lewat titik';

  @override
  String get keywordMethod => 'Metode';

  @override
  String get keywordFitPoints => 'Pas';

  @override
  String get keywordControl => 'Kontrol';

  @override
  String get promptThroughPoint => 'Tentukan titik yang dilewati';

  @override
  String get promptXlineAngle => 'Masukkan sudut garis <0>';

  @override
  String get promptSelectLine => 'Pilih garis lurus';

  @override
  String get promptAngleVertex => 'Tentukan titik sudut';

  @override
  String get promptAngleStart => 'Tentukan titik awal sudut';

  @override
  String get promptAngleEnd => 'Tentukan titik akhir sudut';

  @override
  String get promptOffsetOrThrough => 'Tentukan jarak offset <Lewat titik>';

  @override
  String get noteNotALine => 'Objek itu bukan garis lurus';

  @override
  String get promptSplineMethod =>
      'Gambar melalui titik pas atau dengan titik kontrol?';

  @override
  String get promptFirstControlPoint => 'Tentukan titik kontrol pertama';

  @override
  String get promptNextControlPoint => 'Tentukan titik kontrol berikutnya';

  @override
  String get promptStartTangent =>
      'Tentukan garis singgung awal (Enter untuk ujung alami)';

  @override
  String get promptEndTangent =>
      'Tentukan garis singgung akhir (Enter untuk ujung alami)';

  @override
  String promptDonutInner(String diameter) {
    return 'Tentukan diameter dalam <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Tentukan diameter luar <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Tentukan pusat donat (Enter untuk selesai)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objek: $countString, panjang total $length';
  }

  @override
  String get helpDimradius => 'Jari-jari lingkaran atau busur';

  @override
  String get helpDimdiameter => 'Diameter lingkaran atau busur';

  @override
  String get helpDimangular =>
      'Sudut antara garis, busur, atau pada titik sudut';

  @override
  String get helpDimordinate => 'Koordinat X atau Y sebuah titik';

  @override
  String get helpDimcontinue => 'Dimensi berderet dari yang terakhir';

  @override
  String get helpDimbaseline =>
      'Dimensi dengan pangkal yang sama dengan yang terakhir';

  @override
  String get keywordAligned => 'Sejajar';

  @override
  String get keywordAngular => 'Sudut';

  @override
  String get keywordOrdinate => 'Ordinat';

  @override
  String get keywordContinue => 'Lanjutkan';

  @override
  String get keywordBaseline => 'Garis dasar';

  @override
  String get keywordSelect => 'Pilih';

  @override
  String get keywordXdatum => 'Koordinat X';

  @override
  String get keywordYdatum => 'Koordinat Y';

  @override
  String get promptDimArc => 'Pilih busur atau lingkaran';

  @override
  String get promptDimAngle =>
      'Pilih busur, lingkaran, atau garis (Enter untuk menentukan titik sudut)';

  @override
  String get promptDimSecondLine => 'Pilih garis kedua';

  @override
  String get promptDimVertex => 'Tentukan titik sudut';

  @override
  String get promptDimAngleFirst => 'Tentukan ujung sudut pertama';

  @override
  String get promptDimAngleSecond => 'Tentukan ujung sudut kedua';

  @override
  String get promptDimArcLocation => 'Tentukan letak busur dimensi';

  @override
  String get promptDimFeature => 'Tentukan titik yang akan diukur';

  @override
  String get promptDimLeaderEnd => 'Tentukan ujung garis penunjuk';

  @override
  String get promptDimSelect =>
      'Pilih dimensi yang akan dilanjutkan, dekat ujung yang dipakai';

  @override
  String get noteDimArc => 'Pilih busur atau lingkaran.';

  @override
  String get noteDimAngle => 'Pilih busur, lingkaran, atau garis.';

  @override
  String get noteDimLine => 'Pilih garis.';

  @override
  String get noteDimParallel =>
      'Garis-garis itu sejajar, jadi tidak ada sudut di antaranya.';

  @override
  String get noteDimNone => 'Belum ada dimensi yang dapat dilanjutkan.';

  @override
  String get noteDimContinue =>
      'Dimensi jari-jari dan diameter tidak dapat dilanjutkan.';

  @override
  String get commandPedit => 'Edit polyline';

  @override
  String get helpPedit => 'Edit polyline: gabung, lebar, titik sudut, kurva';

  @override
  String get keywordOpen => 'Buka';

  @override
  String get keywordDecurve => 'Luruskan';

  @override
  String get keywordReverse => 'Balik';

  @override
  String get keywordAddVertex => 'Tambah titik sudut';

  @override
  String get keywordRemoveVertex => 'Hapus titik sudut';

  @override
  String get keywordMultiple => 'Beberapa';

  @override
  String get promptPedit => 'Pilih polyline, garis, atau busur';

  @override
  String get promptPeditOption =>
      'Pilih yang akan diubah (Enter untuk selesai)';

  @override
  String get promptPeditWidth => 'Tentukan lebar baru untuk semua segmen';

  @override
  String get promptAddVertex =>
      'Klik polyline di tempat titik sudut baru (Enter jika selesai)';

  @override
  String get promptPlaceVertex => 'Tentukan lokasi titik sudut baru';

  @override
  String get promptRemoveVertex =>
      'Klik titik sudut yang akan dihapus (Enter jika selesai)';

  @override
  String get notePeditUnsupported =>
      'Hanya polyline, garis, dan busur yang dapat diedit dengan cara ini';

  @override
  String get notePeditNoCurve => 'Kurva memerlukan sedikitnya tiga titik';

  @override
  String get noteVertexNeeded => 'Polyline memerlukan titik sudut yang tersisa';

  @override
  String get osnapTangent => 'Garis singgung';

  @override
  String get osnapNone => 'Tidak ada';

  @override
  String noteNoSnap(String snap) {
    return 'Tidak ditemukan di sini: $snap';
  }

  @override
  String get noteHeightIgnored => 'Nilai Z diabaikan';

  @override
  String get helpMspace => 'Kerjakan model di dalam viewport pada layout';

  @override
  String get helpPspace => 'Kembali dari viewport ke layout';

  @override
  String get noteNoViewport =>
      'Layout ini tidak memiliki viewport untuk bekerja. Gambar dengan MVIEW.';

  @override
  String get freezeInViewport => 'Bekukan di viewport ini';

  @override
  String get thawInViewport => 'Cairkan di viewport ini';

  @override
  String get keywordStyle => 'Gaya';

  @override
  String get newLayout => 'Layout baru';

  @override
  String get copyLayout => 'Salin layout';

  @override
  String get renameLayout => 'Ganti nama layout';

  @override
  String get deleteLayout => 'Hapus layout';

  @override
  String get pageSetup => 'Penyiapan halaman';

  @override
  String get layoutMenu => 'Opsi layout';

  @override
  String get layoutNameTaken => 'Layout dengan nama itu sudah ada';

  @override
  String get layoutNameInvalid =>
      'Nama tidak boleh lebih dari 255 karakter atau memuat < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Awan revisi';

  @override
  String get commandOverkill => 'Hapus duplikat';

  @override
  String get commandPurge => 'Bersihkan';

  @override
  String get helpCloud => 'Awan revisi di sekitar perubahan';

  @override
  String get helpOverkill => 'Hapus objek duplikat dan tumpang tindih';

  @override
  String get helpPurge => 'Hapus blok, layer, dan gaya yang tidak dipakai';

  @override
  String get keywordArcLength => 'Panjang busur';

  @override
  String get keywordRectangular => 'Persegi panjang';

  @override
  String get keywordPolygonal => 'Poligon';

  @override
  String get keywordBlocks => 'Blok';

  @override
  String get keywordLayers => 'Layer';

  @override
  String get keywordLinetypes => 'Jenis garis';

  @override
  String get keywordTextStyles => 'Gaya teks';

  @override
  String get keywordDimStyles => 'Gaya dimensi';

  @override
  String promptCloudArc(String length) {
    return 'Tentukan panjang busur <$length>';
  }

  @override
  String get promptCloudObject => 'Pilih objek yang akan dijadikan awan';

  @override
  String get promptPurge => 'Pilih yang akan dihapus (Enter untuk selesai)';

  @override
  String get noteCloudUnsupported => 'Objek itu tidak dapat dijadikan awan';

  @override
  String get noteNoDuplicates => 'Tidak ada objek duplikat atau tumpang tindih';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplikat dihapus: $duplicatesString, digabung ke objek lain: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Tidak ada yang tidak terpakai';

  @override
  String noteUnused(String list) {
    return 'Tidak dipakai: $list';
  }

  @override
  String notePurged(String list) {
    return 'Dihapus: $list';
  }

  @override
  String get promptBlocksAlong => 'Putar blok mengikuti objek? <Ya>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blok ditambahkan: $countString';
  }

  @override
  String get commandClipViewport => 'Potong viewport';

  @override
  String get helpVpclip => 'Potong viewport ke bentuk lain';

  @override
  String get promptViewport => 'Pilih viewport';

  @override
  String get promptViewportShape =>
      'Pilih objek tertutup sebagai tepi viewport';

  @override
  String get noteViewportShape =>
      'Viewport dapat dipotong ke polyline tertutup, lingkaran, elips, atau spline tertutup yang rata pada lembar.';

  @override
  String get keywordDelete => 'Hapus';

  @override
  String get promptLeaderStart => 'Tentukan yang ditunjuk panah';

  @override
  String get promptLeaderNext =>
      'Tentukan titik berikutnya (Enter untuk mengetik catatan)';

  @override
  String get promptLeaderText => 'Masukkan catatan (Enter untuk tanpa catatan)';

  @override
  String get helpLeader => 'Panah dengan catatan';

  @override
  String get promptPolyline2d => 'Pilih polilini 2D';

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

    return 'Sudut diubah: $doneString, dibiarkan: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER berlaku untuk garis dan untuk dua segmen dari satu polilini 2D.';

  @override
  String get keywordArea => 'Luas';

  @override
  String get keywordDimensions => 'Dimensi';

  @override
  String promptLineWidth(String width) {
    return 'Tentukan lebar garis <$width>';
  }

  @override
  String get promptRectArea => 'Masukkan luas persegi panjang';

  @override
  String get promptRectWidth => 'Tentukan lebar persegi panjang';

  @override
  String get promptRectHeight => 'Tentukan tinggi persegi panjang';

  @override
  String get promptRectSide =>
      'Klik di sisi sudut tempat persegi panjang diletakkan';

  @override
  String get keywordTwoTangents => '2 singgung, jari-jari';

  @override
  String get keywordThreeTangents => '3 singgung';

  @override
  String get promptTangentFirst =>
      'Pilih objek pertama yang disinggung lingkaran';

  @override
  String get promptTangentSecond =>
      'Pilih objek kedua yang disinggung lingkaran';

  @override
  String get promptTangentThird =>
      'Pilih objek ketiga yang disinggung lingkaran';

  @override
  String promptTangentRadius(String radius) {
    return 'Tentukan jari-jari lingkaran <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Lingkaran dapat menyinggung garis, busur, lingkaran, dan polilini 2D.';

  @override
  String get noteNoTangentCircle =>
      'Tidak ada lingkaran seperti itu yang menyinggung objek ini.';

  @override
  String get commandExtrude => 'Ekstrusi';

  @override
  String get commandRevolve => 'Putar';

  @override
  String get commandSweep => 'Sapuan';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Buat solid dengan menaikkan garis tepi';

  @override
  String get helpRevolve =>
      'Buat solid dengan memutar garis tepi mengelilingi sumbu';

  @override
  String get helpSweep =>
      'Buat solid dengan membawa garis tepi sepanjang jalur';

  @override
  String get helpLoft => 'Buat solid di antara garis tepi yang bertumpuk';

  @override
  String get keywordTaper => 'Kemiringan';

  @override
  String promptExtrudeHeight(String height) {
    return 'Tentukan tinggi ekstrusi <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Tentukan sudut kemiringan <$angle>';
  }

  @override
  String get promptAxisStart => 'Tentukan awal sumbu';

  @override
  String get promptAxisEnd => 'Tentukan akhir sumbu';

  @override
  String get promptAxisObject => 'Pilih garis sebagai sumbu';

  @override
  String promptRevolveAngle(String angle) {
    return 'Tentukan sudut putaran <$angle>';
  }

  @override
  String get promptSweepPath => 'Pilih jalur sapuan';

  @override
  String get notePathUnsupported =>
      'Jalur dapat berupa garis, kurva, heliks, atau polilini 2D. Polilini 3D dan garis miring belum bisa.';

  @override
  String get promptLoftSection =>
      'Pilih garis tepi tertutup dari bawah ke atas (Enter jika selesai)';

  @override
  String get promptLoftTip => 'Tentukan titik tempat solid berakhir';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Tentukan tinggi garis tepi $number di atas yang sebelumnya <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Diperlukan garis tepi tertutup: lingkaran, polilini tertutup, atau garis dan busur yang bertemu.';

  @override
  String noteSolidFailed(String reason) {
    return 'Solid tidak dapat dibuat: $reason';
  }

  @override
  String get commandUnion => 'Gabungan';

  @override
  String get commandSubtract => 'Pengurangan';

  @override
  String get commandIntersect => 'Irisan';

  @override
  String get helpUnion => 'Gabungkan benda padat menjadi satu';

  @override
  String get helpSubtract => 'Kurangkan benda padat dari yang lain';

  @override
  String get helpIntersect => 'Sisakan hanya bagian bersama benda padat';

  @override
  String get promptSolidsToCombine =>
      'Pilih benda padat yang akan digabungkan (Enter jika selesai)';

  @override
  String get promptSolidsToCutAway =>
      'Pilih benda padat yang akan dikurangkan (Enter jika selesai)';

  @override
  String get noteNeedsSolids => 'Benda padat yang dipilih tidak cukup.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dilewati: $countString. Part pelat logam, part yang dicerminkan atau diregangkan, dan objek lain tidak dapat digabungkan.';
  }

  @override
  String get noteSeenFromEdge =>
      'Putar tampilan sedikit: bidang gambar terlihat dari tepinya';

  @override
  String get showAllLayers => 'Tampilkan semua lapisan';

  @override
  String get hideAllLayers => 'Sembunyikan semua lapisan';

  @override
  String get promptPartsToCutFrom =>
      'Pilih solid atau satu komponen pelat logam yang akan dipotong (Enter jika selesai)';

  @override
  String get noteSheetAlone =>
      'Pelat logam dipotong satu komponen setiap kali. Komponen lain dilewati.';

  @override
  String get commandScanAlign => 'Luruskan pindaian';

  @override
  String get helpScanAlign => 'Buat pindaian 3D datar, siku, dan di titik nol';

  @override
  String get promptScanLevel =>
      'Klik lantai atau permukaan lain untuk didatarkan, atau tekan Enter untuk melewati';

  @override
  String get promptScanSquare =>
      'Klik dinding atau sisi untuk disejajarkan dengan X dan Y, atau tekan Enter untuk melewati';

  @override
  String get promptScanZero =>
      'Klik titik yang akan diletakkan di X 0, Y 0, atau tekan Enter untuk selesai';

  @override
  String get promptScanLooking => 'Mencari lantai dan dinding…';

  @override
  String get keywordAutomatic => 'Otomatis';

  @override
  String get noteNeedsScan => 'Klik pindaian 3D, di tampilan 3D';

  @override
  String get noteScanNotFlat => 'Tidak ada permukaan datar di sana';

  @override
  String get noteScanNotUpright => 'Itu mendatar. Klik sesuatu yang tegak.';

  @override
  String measureGap(String length) {
    return 'Antar permukaan $length';
  }

  @override
  String get helpMove3d =>
      'Pindahkan objek ke segala arah, termasuk ke atas dan ke bawah';

  @override
  String get helpRotate3d =>
      'Putar objek terhadap sumbu yang melalui suatu titik';

  @override
  String get helpRotateAxis =>
      'Putar objek terhadap sembarang garis dalam ruang';

  @override
  String get helpScale3d => 'Skalakan objek terhadap suatu titik dalam ruang';

  @override
  String get helpMirror3d => 'Cerminkan objek pada sembarang bidang';

  @override
  String get helpArray3d =>
      'Salin objek dalam baris, kolom, dan tingkat, atau mengelilingi sumbu';

  @override
  String get promptAxisThrough => 'Tentukan titik pada sumbu';

  @override
  String get promptAxisCurve => 'Pilih garis, lingkaran, atau busur';

  @override
  String get promptAxisDirection => 'Tentukan arah sumbu';

  @override
  String get promptAngleOrStart => 'Tentukan sudut rotasi atau titik awal';

  @override
  String get promptPlaneFirst => 'Tentukan titik pertama pada bidang cermin';

  @override
  String get promptPlaneSecond => 'Tentukan titik kedua pada bidang cermin';

  @override
  String get promptPlaneThird => 'Tentukan titik ketiga pada bidang cermin';

  @override
  String get promptPlaneThrough => 'Tentukan titik pada bidang';

  @override
  String get promptPlaneFacing => 'Tentukan titik yang dihadapi bidang';

  @override
  String get promptPlaneObject =>
      'Pilih lingkaran, busur, polyline datar, atau muka';

  @override
  String get promptArrayType => 'Tentukan jenis larik';

  @override
  String get promptArrayLevels => 'Masukkan jumlah tingkat <1>';

  @override
  String get promptArrayLevelGap => 'Tentukan jarak antartingkat';

  @override
  String get promptArrayTurn => 'Putar salinannya?';

  @override
  String get noteNoAxis => 'Objek itu tidak punya sumbu';

  @override
  String get noteNoPlane => 'Objek itu tidak datar';

  @override
  String get keywordXaxis => 'Sumbu X';

  @override
  String get keywordYaxis => 'Sumbu Y';

  @override
  String get keywordZaxis => 'Sumbu Z';

  @override
  String get keywordFree => 'Bebas';

  @override
  String get keywordView => 'Tampilan';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Iris pindaian';

  @override
  String get helpScanSlice =>
      'Iris pindaian 3D menjadi garis, busur, dan lingkaran';

  @override
  String get promptScanSlice =>
      'Klik pindaian pada ketinggian yang akan diiris, atau ketik ketinggiannya';

  @override
  String get promptScanSliceFrom => 'Klik titik yang dilalui irisan tegak';

  @override
  String get promptScanSliceTo => 'Klik titik kedua untuk irisan tegak';

  @override
  String get promptScanThickness =>
      'Ketik tebal lapisan titik, atau tekan Enter untuk otomatis';

  @override
  String get promptScanCutting => 'Mencari garis dan busur…';

  @override
  String get keywordUpright => 'Tegak';

  @override
  String get keywordLevel => 'Mendatar';

  @override
  String get keywordThickness => 'Tebal';

  @override
  String get noteScanNothingCut =>
      'Tidak ada garis di sana. Coba ketinggian atau tempat lain.';

  @override
  String noteScanCut(int count) {
    return '$count garis tepi digambar di layer Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Komponen pelat logam tidak diskalakan: ubah ukurannya saja';

  @override
  String get noteDimUnsure =>
      'Ukuran sebenarnya antara titik-titik ini tidak dapat diketahui dari tampilan ini, jadi dimensi menampilkan tanda tanya merah. Pilih titik pada tepi komponen, atau tampilan yang memperlihatkannya lurus dari depan.';

  @override
  String get noteDimAtAngle =>
      'Tampilan ini miring, jadi ukurannya adalah ukuran di lembar. Pilih kedua titik pada tepi model untuk ukuran sebenarnya.';

  @override
  String get commandHelix => 'Heliks';

  @override
  String get helpHelix =>
      'Gambar heliks, untuk menyapu pegas atau ulir di sepanjangnya';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Tentukan radius atas <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Tentukan diameter atas <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Tentukan tinggi heliks <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Tentukan jumlah lilitan <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Tentukan tinggi tiap lilitan <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Heliks dapat memiliki hingga 500 lilitan.';

  @override
  String get keywordTurns => 'Lilitan';

  @override
  String get keywordPitch => 'Jarak ulir';

  @override
  String get keywordLeftHand => 'Kiri';

  @override
  String get keywordRightHand => 'Kanan';

  @override
  String get noteFitsRefuse =>
      'Pemasangan tidak mengizinkannya, tidak ada yang dipindahkan';

  @override
  String get noteFitsShort => 'Pemasangan menahannya sebelum sampai di sana';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Komponen terpasang yang ikut pindah: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Komponen yang kehilangan pemasangannya: $countString';
  }

  @override
  String get commandViewportSettings => 'Pengaturan viewport';

  @override
  String get helpVpset => 'Nama, skala, tampilan, dan kunci viewport';

  @override
  String get promptViewportSetting => 'Apa yang diubah';

  @override
  String get promptViewportName => 'Nama viewport';

  @override
  String get promptViewportScale => 'Skala, misalnya 1:50';

  @override
  String get promptViewportView => 'Dilihat dari mana';

  @override
  String get noteViewportLocked =>
      'Viewport terkunci. Buka kuncinya untuk mengubah skala atau tampilannya.';

  @override
  String get keywordOn => 'Aktif';

  @override
  String get keywordUnlock => 'Buka kunci';

  @override
  String get viewCurrent => 'Tampilan 3D saat ini';

  @override
  String get viewTop => 'Atas';

  @override
  String get viewBottom => 'Bawah';

  @override
  String get viewFront => 'Depan';

  @override
  String get viewBack => 'Belakang';

  @override
  String get viewLeft => 'Kiri';

  @override
  String get viewRight => 'Kanan';

  @override
  String get viewSouthwest => 'Isometrik barat daya';

  @override
  String get viewSoutheast => 'Isometrik tenggara';

  @override
  String get viewNortheast => 'Isometrik timur laut';

  @override
  String get viewNorthwest => 'Isometrik barat laut';

  @override
  String get commandViewBase => 'Tampak 2D';

  @override
  String get commandViewProj => 'Tampak proyeksi';

  @override
  String get commandFlatshot => 'Garis datar';

  @override
  String get helpViewBase =>
      'Gambar bagian 3D dari satu sisi, lalu sisi di sebelahnya';

  @override
  String get helpViewProj => 'Gambar sisi di sebelah tampak 2D';

  @override
  String get helpFlatshot =>
      'Gambar bagian 3D seperti terlihat sekarang, sebagai garis biasa';

  @override
  String get promptSelectParts =>
      'Pilih bagian 3D, atau tekan Enter untuk seluruh model';

  @override
  String get promptViewSide => 'Pilih sisi yang dilihat';

  @override
  String promptViewScale(String scale) {
    return 'Tentukan skala tampak, misalnya 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Pilih tampak 2D';

  @override
  String get promptViewPosition => 'Tentukan posisi tampak';

  @override
  String get promptProjectedView =>
      'Tentukan posisi tampak proyeksi, atau tekan Enter untuk selesai';

  @override
  String get noteNoParts => 'Tidak ada bagian 3D untuk digambar';

  @override
  String get noteHiddenLinesOn => 'Garis tersembunyi akan ditampilkan';

  @override
  String get noteHiddenLinesOff => 'Garis tersembunyi tidak akan ditampilkan';

  @override
  String get noteTangentLinesOn => 'Garis singgung akan ditampilkan';

  @override
  String get noteTangentLinesOff => 'Garis singgung tidak akan ditampilkan';

  @override
  String noteNotAScale(String text) {
    return '$text bukan skala';
  }

  @override
  String get keywordOrientation => 'Orientasi';

  @override
  String get keywordHidden => 'Garis tersembunyi';

  @override
  String get keywordTangent => 'Garis singgung';

  @override
  String get keywordThirdAngle => 'Sudut ketiga';

  @override
  String get keywordFirstAngle => 'Sudut pertama';

  @override
  String get keywordSwIso => 'Isometrik barat daya';

  @override
  String get keywordSeIso => 'Isometrik tenggara';

  @override
  String get keywordNeIso => 'Isometrik timur laut';

  @override
  String get keywordNwIso => 'Isometrik barat laut';

  @override
  String get promptExtrudeFrom =>
      'Tentukan titik, lalu seberapa jauh ujung lain bergeser ke samping';

  @override
  String get promptExtrudeTo => 'Tentukan ke mana ujung lain dari titik itu';

  @override
  String get promptExtrudePath => 'Pilih garis miring atau kurva untuk diikuti';

  @override
  String get keywordPath => 'Jalur';

  @override
  String get keywordSmooth => 'Halus';

  @override
  String get keywordStraight => 'Lurus';

  @override
  String get keywordNormal => 'Ujung tegak lurus';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count dimensi pada tata letak tidak lagi cocok dengan model. Semuanya ditandai merah: seret ujungnya ke tempat yang benar.',
      one: '1 dimensi pada tata letak tidak lagi cocok dengan model. Dimensi itu ditandai merah: seret ujungnya ke tempat yang benar.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Tampak potongan';

  @override
  String get helpViewSection => 'Potong bagian sepanjang garis pada tampak 2D';

  @override
  String get promptSectionStart => 'Tentukan awal garis potong';

  @override
  String get promptSectionNext => 'Tentukan titik berikutnya dari garis potong';

  @override
  String get promptSectionMiddle =>
      'Tentukan tempat potongan berakhir, di tengah bagian';

  @override
  String get promptSectionPosition => 'Tentukan posisi tampak potongan';

  @override
  String get keywordFullSection => 'Potongan penuh';

  @override
  String get keywordHalfSection => 'Potongan setengah';

  @override
  String get keywordSteppedSection => 'Potongan bertingkat';

  @override
  String get commandScanFit => 'Paskan komponen ke pindaian';

  @override
  String get helpScanFit =>
      'Paskan komponen pelat logam yang dapat diedit ke pindaian 3D-nya';

  @override
  String get commandScanCompare => 'Bandingkan pindaian dengan komponen';

  @override
  String get helpScanCompare =>
      'Tampilkan dengan warna seberapa jauh pindaian 3D dari komponen';

  @override
  String get keywordRound => 'Bulatkan';

  @override
  String get keywordOtherside => 'Sisi lain';

  @override
  String promptScanFit(String size) {
    return 'Tekan Enter untuk memaskan komponen pelat logam ke pindaian, dengan ukuran dibulatkan ke $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Klik pindaian yang akan dipaskan dengan komponen pelat logam, dengan ukuran dibulatkan ke $size';
  }

  @override
  String get promptScanFitRound =>
      'Ketik pembulatan ukuran, atau 0 untuk membiarkannya seperti terukur';

  @override
  String get promptScanFitThickness =>
      'Ketik tebal pelat, atau tekan Enter untuk mengukurnya';

  @override
  String get promptScanFitting => 'Mencari sisi datar, tekukan, dan lubang…';

  @override
  String get promptScanComparing => 'Mengukur jarak pindaian ke komponen…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Pelat setebal $thickness (terukur $measured), tekukan: $bends, lubang: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Pelat setebal $thickness, tekukan: $bends, lubang: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Separuh pindaian berada dalam $half dari komponen, 95% dalam $most';
  }

  @override
  String get noteScanUnproven =>
      'Belum terbukti pada pindaian nyata. Periksa ukuran pada komponen asli sebelum membuat apa pun.';

  @override
  String get noteScanSideUnknown =>
      'Pindaian tidak menunjukkan di sisi mana materialnya. Jika salah, urungkan dan gunakan “Sisi lain”.';

  @override
  String get noteScanOtherSideOn => 'Material berada di sisi lain pindaian';

  @override
  String get noteScanOtherSideOff =>
      'Material berada di sisi pindaian yang paling mungkin';

  @override
  String noteScanLeftOut(int count) {
    return 'Potongan datar yang dilewati karena tekukan penyambung tidak ditemukan: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Celah pindaian yang diisi: $count. Pastikan tidak ada yang merupakan lubang.';
  }

  @override
  String get noteScanFewEdges =>
      'Tepi pelat hampir tidak ada di pindaian, jadi garis luarnya kurang pasti';

  @override
  String get noteScanOneSide =>
      'Hanya satu sisi pelat yang ada di pindaian, jadi tebalnya tidak dapat diukur';

  @override
  String get noteScanNoSheet => 'Tidak ada pelat datar di pindaian';

  @override
  String get noteScanNoFit =>
      'Tidak ada komponen pelat logam yang cocok dengan pindaian';

  @override
  String get noteScanNoPart => 'Tidak ada komponen di dekat pindaian';

  @override
  String get scanLegendInside => 'Di dalam';

  @override
  String get scanLegendOutside => 'Di luar';

  @override
  String get scanLegendFar => 'Abu-abu tidak dekat dengan komponen';

  @override
  String get commandViewEdit => 'Edit tampak';

  @override
  String get helpViewEdit => 'Ubah garis dan skala tampak 2D';

  @override
  String get promptSelectViews => 'Pilih tampak 2D';

  @override
  String get promptEditView =>
      'Pilih yang akan diubah, atau tekan Enter untuk selesai';

  @override
  String get noteNoViews =>
      'Tidak ada tampak 2D dari bagian 3D di antara objek ini';

  @override
  String get noteCenterLinesOn => 'Garis sumbu akan ditampilkan';

  @override
  String get noteCenterLinesOff => 'Garis sumbu tidak akan ditampilkan';

  @override
  String get keywordCenterLines => 'Garis sumbu';

  @override
  String get commandFourViews => 'Empat tampilan';

  @override
  String get helpVports =>
      'Tampilan depan, atas, samping, dan sudut dari model pada tata letak';

  @override
  String promptFourViews(String projection) {
    return 'Sudut pertama untuk empat tampilan ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Tidak ada yang dapat ditampilkan di model, atau tidak ada ruang untuk tampilan.';

  @override
  String get commandAlignViewport => 'Ratakan viewport';

  @override
  String get helpVpalign => 'Ratakan isi viewport dengan viewport lain';

  @override
  String get promptAlignViewportTo => 'Viewport acuan';

  @override
  String get promptAlignViewport => 'Viewport yang akan diratakan';

  @override
  String get noteViewportsNotInLine =>
      'Kedua tampilan ini tidak memiliki arah yang sama untuk diratakan.';

  @override
  String get selectLayerObjects => 'Pilih objeknya';

  @override
  String get zoomToLayer => 'Perbesar ke lapisan';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Tidak ada yang bisa ditampilkan atau dipilih di lapisan $layer di sini.';
  }

  @override
  String get commandLayerCurrent => 'Jadikan lapisan aktif';

  @override
  String get commandToCurrentLayer => 'Pindahkan ke lapisan aktif';

  @override
  String get commandThawLayers => 'Cairkan semua lapisan';

  @override
  String get commandTurnOnLayers => 'Nyalakan semua lapisan';

  @override
  String get promptLayerObject => 'Pilih objek pada lapisan';

  @override
  String noteCurrentLayer(String name) {
    return 'Lapisan aktif: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Lapisan aktif tidak dapat dibekukan';

  @override
  String get commandViewportLayers => 'Layer viewport';

  @override
  String get helpVplayer =>
      'Sembunyikan atau ubah warna layer di satu viewport saja';

  @override
  String get promptViewportLayers =>
      'Klik objek pada layer, atau ketik nama layer';

  @override
  String promptViewportLayer(String layers) {
    return '$layers di viewport ini';
  }

  @override
  String get promptLayerColor =>
      'Nomor warna (1 sampai 255) atau merah,hijau,biru';

  @override
  String noteNoSuchLayer(String name) {
    return 'Tidak ada layer bernama $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name bukan warna';
  }

  @override
  String get keywordReset => 'Atur ulang';

  @override
  String onlyInViewport(String viewport) {
    return 'Hanya di $viewport';
  }

  @override
  String get colorInViewport => 'Warna di viewport ini';

  @override
  String get colorAsLayer => 'Sama dengan layer';

  @override
  String get undoRenameBlock => 'Ganti nama blok';

  @override
  String get undoDeleteBlock => 'Hapus blok';

  @override
  String get selectBlockCopies => 'Pilih salinannya';

  @override
  String get zoomToBlockCopies => 'Zoom ke salinannya';

  @override
  String noteBlockNotHere(String name) {
    return 'Blok \"$name\" tidak punya salinan di sini untuk ditampilkan atau dipilih.';
  }

  @override
  String get commandViewDetail => 'Tampak detail';

  @override
  String get helpViewDetail =>
      'Gambar sebagian tampak 2D pada skala lebih besar';

  @override
  String get promptDetailCenter => 'Tentukan pusat detail';

  @override
  String get promptDetailRadius => 'Tentukan radius detail';

  @override
  String get promptDetailPosition => 'Tentukan posisi tampak detail';

  @override
  String get commandViewBreak => 'Potong tampak';

  @override
  String get helpViewBreak => 'Hilangkan bagian tengah tampak 2D yang panjang';

  @override
  String get promptBreakStart => 'Tentukan awal bagian yang dihilangkan';

  @override
  String get promptBreakEnd => 'Tentukan akhir bagian yang dihilangkan';

  @override
  String get noteBreakTooShort => 'Bagian itu terlalu pendek untuk dihilangkan';

  @override
  String get keywordRestoreView => 'Pulihkan';

  @override
  String get commandViewUpdate => 'Perbarui tampak';

  @override
  String get helpViewUpdate => 'Gambar ulang tampak 2D setelah bagian diubah';

  @override
  String get promptUpdateViews =>
      'Pilih tampak 2D, atau tekan Enter untuk semuanya';

  @override
  String get noteViewsUpdated => 'Tampak sudah diperbarui';

  @override
  String get noteViewsKept =>
      'Tampak dari bagian yang sudah tidak ada dibiarkan apa adanya. Yang lain sudah diperbarui.';

  @override
  String get commandRuledShell => 'Cangkang bergaris';

  @override
  String get helpRuledShell =>
      'Menekuk pelat di antara dua garis tepi, seperti untuk saluran udara';

  @override
  String get keywordInside => 'Dalam';

  @override
  String get keywordOutside => 'Luar';

  @override
  String get promptRuledLower =>
      'Pilih garis tepi bawah, tertutup atau terbuka';

  @override
  String get promptRuledUpper => 'Pilih garis tepi atas';

  @override
  String promptRuledHeight(String distance) {
    return 'Tentukan tinggi garis tepi atas di atas yang bawah <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Tentukan ketebalan pelat <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Tentukan radius tekukan dalam <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Pilih lingkaran, busur, atau polyline tanpa kurva bebas.';

  @override
  String get noteRuledMixed =>
      'Kedua garis tepi harus sama-sama tertutup atau sama-sama terbuka.';

  @override
  String get commandXattach => 'Lampirkan gambar';

  @override
  String get commandXref => 'Referensi eksternal';

  @override
  String get helpXref =>
      'Muat ulang, lepaskan, atau satukan referensi eksternal';

  @override
  String promptXrefPlace(String name) {
    return 'Tentukan letak $name';
  }

  @override
  String get promptXrefName => 'Masukkan nama referensi';

  @override
  String promptXrefAction(String name) {
    return 'Apa yang dilakukan dengan $name?';
  }

  @override
  String get noteNoXrefs => 'Gambar ini tidak menampilkan file lain.';

  @override
  String noteXrefNotRead(String name) {
    return 'File $name belum dibaca.';
  }

  @override
  String get keywordReload => 'Muat ulang';

  @override
  String get keywordDetach => 'Lepaskan';

  @override
  String get keywordBind => 'Satukan';

  @override
  String get noteSheetJoinAlone =>
      'Solid digabungkan ke satu komponen pelat logam setiap kali. Komponen lain dilewati.';

  @override
  String get commandPull => 'Dorong dan tarik';

  @override
  String get helpPull => 'Tarik muka datar solid ke luar, atau dorong ke dalam';

  @override
  String get promptPullFace => 'Pilih muka datar sebuah solid';

  @override
  String get promptPullDistance =>
      'Tentukan seberapa jauh muka ditarik keluar, di bawah nol untuk mendorongnya';

  @override
  String get notePullFlat => 'Hanya muka datar solid yang dapat ditarik.';

  @override
  String get notePullSheet =>
      'Muka komponen pelat logam tidak dapat ditarik. Ubah panjang flensanya saja.';

  @override
  String get notePullLinked => 'Komponen itu milik berkas lain. Ubah di sana.';

  @override
  String get notePullNone => 'Tidak ada solid di titik itu.';

  @override
  String get commandCutView => 'Tampilan terpotong';

  @override
  String get helpCutView =>
      'Potong tampilan 3D dengan bidang untuk melihat ke dalam';

  @override
  String get promptCutFace =>
      'Klik muka untuk memotong sepanjang muka itu, atau bagian dalam lubang untuk memotong lewat tengahnya';

  @override
  String get promptCutAt => 'Klik atau ketik tempat memotong';

  @override
  String get noteCutNothing => 'Tidak ada yang bisa dipotong dalam 3D.';

  @override
  String get keywordFlip => 'Balik';

  @override
  String get commandShell => 'Kosongkan';

  @override
  String get helpShell =>
      'Kosongkan bagian dalam benda padat dengan beberapa muka tetap terbuka';

  @override
  String get promptShellFaces => 'Klik muka benda padat yang dibiarkan terbuka';

  @override
  String promptShellWall(String thickness) {
    return 'Klik muka terbuka lainnya, atau ketik tebal dinding, di bawah nol untuk dinding di luar <$thickness>';
  }

  @override
  String get noteShellOther => 'Semua muka harus pada satu benda padat.';

  @override
  String get noteShellSheet => 'Komponen pelat logam tidak dapat dikosongkan.';

  @override
  String get keywordClosed => 'Tertutup';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Tentukan bahan komponen, untuk tampilan dan beratnya';

  @override
  String get promptMaterialParts => 'Pilih komponen';

  @override
  String promptMaterialNow(String material) {
    return 'Pilih material, sekarang $material';
  }

  @override
  String get promptMaterial => 'Pilih material';

  @override
  String get promptMaterialName => 'Ketik nama material';

  @override
  String promptMaterialDensity(String density) {
    return 'Ketik massa jenis dalam g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Pilih kilap permukaan';

  @override
  String get noteMaterialNone =>
      'Tidak ada yang merupakan komponen yang bisa diberi material.';

  @override
  String get noteMaterialDensity => 'Massa jenis harus di atas nol.';

  @override
  String noteMaterialMass(String mass) {
    return 'Berat: $mass kg';
  }

  @override
  String get keywordOther => 'Lainnya';

  @override
  String get keywordNone => 'Tidak ada';

  @override
  String get keywordFinish => 'Permukaan';

  @override
  String get materialSteel => 'Baja';

  @override
  String get materialStainless => 'Baja tahan karat';

  @override
  String get materialGalvanized => 'Baja galvanis';

  @override
  String get materialPainted => 'Baja dicat';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Kuningan';

  @override
  String get materialCopper => 'Tembaga';

  @override
  String get materialPlastic => 'Plastik';

  @override
  String get materialRubber => 'Karet';

  @override
  String get materialWood => 'Kayu';

  @override
  String get finishPlain => 'Biasa';

  @override
  String get finishMatte => 'Doff';

  @override
  String get finishGlossy => 'Mengilap';

  @override
  String get finishBrushed => 'Disikat';

  @override
  String get finishPolished => 'Dipoles';

  @override
  String get commandLight => 'Cahaya';

  @override
  String get helpLight => 'Pilih dari mana cahaya di tampilan 3D datang';

  @override
  String get promptLight => 'Klik dari mana cahaya datang';

  @override
  String promptLightSide(String angle) {
    return 'Ketik seberapa jauh dari kanan, dalam derajat, di bawah nol untuk kiri <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Ketik arahnya pada denah, dalam derajat dari X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Ketik seberapa jauh dari atas, dalam derajat <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Ketik kecerahannya, dalam persen <$percent>';
  }

  @override
  String get noteLightNoView => 'Putar gambar dalam 3D dahulu.';

  @override
  String get noteLightBrightness => 'Kecerahan harus antara 20 dan 300 persen.';

  @override
  String get keywordBrightness => 'Kecerahan';

  @override
  String get keywordViewer => 'Pengamat';

  @override
  String get keywordModel => 'Model';
}
