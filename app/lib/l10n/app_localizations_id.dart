// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Lihat dan edit gambar DWG, DXF, dan DGN';

  @override
  String get openDrawing => 'Buka gambar';

  @override
  String get newDrawing => 'Gambar baru';

  @override
  String get sampleModel => 'Model contoh';

  @override
  String dropHint(String shortcut) {
    return 'atau letakkan file di sini · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 dan V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Terbaru';

  @override
  String get clearRecent => 'Hapus';

  @override
  String get removeFromList => 'Hapus dari daftar';

  @override
  String get cancel => 'Batal';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Tutup';

  @override
  String get discardTitle => 'Buang perubahan?';

  @override
  String discardBody(String name) {
    return '$name memiliki perubahan yang belum disimpan.';
  }

  @override
  String get discard => 'Buang';

  @override
  String overwriteTitle(String name) {
    return 'Timpa $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Akan dihapus dari file: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Akan disimpan dalam bentuk sederhana: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Sebagian file ini tidak dapat dibaca dan akan hilang.';

  @override
  String dgnUnsaved(String items) {
    return 'Perubahan yang tidak dapat disimpan sebagai DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Menyimpan sebagai DGN adalah fitur baru. Periksa file yang disimpan di MicroStation sebelum mengandalkannya.';

  @override
  String get saveCopy => 'Simpan salinan…';

  @override
  String get overwrite => 'Timpa';

  @override
  String get untitled => 'Tanpa judul';

  @override
  String get drawing => 'Gambar';

  @override
  String get dxfFileType => 'Gambar DXF';

  @override
  String get dgnFileType => 'Gambar DGN';

  @override
  String get drawingsFileType => 'Gambar';

  @override
  String couldNotSave(String name, String error) {
    return 'Tidak dapat menyimpan $name: $error';
  }

  @override
  String saved(String name) {
    return '$name disimpan';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Tidak dapat membuka pemilih file: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Tidak dapat membaca $name. File mungkin telah dipindahkan atau dihapus.';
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
          'Sebagian gambar ini tidak dapat dibaca ($countString galat). Lihat info gambar.',
      one: 'Sebagian gambar ini tidak dapat dibaca (1 galat). Lihat info gambar.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Bukan file DWG, DXF, DGN, STEP, IGES, SAT, atau PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Tidak dapat membaca $name: $error';
  }

  @override
  String opening(String name) {
    return 'Membuka $name…';
  }

  @override
  String get dropToOpen =>
      'Letakkan file DWG, DXF, DGN, STEP, IGES, SAT, atau PDF untuk membukanya';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Tutup';

  @override
  String repeatCommand(String command) {
    return 'Ulangi $command';
  }

  @override
  String get undo => 'Urungkan';

  @override
  String undoNamed(String label) {
    return 'Urungkan $label';
  }

  @override
  String get redo => 'Ulangi';

  @override
  String redoNamed(String label) {
    return 'Ulangi $label';
  }

  @override
  String get deselectAll => 'Batalkan semua pilihan';

  @override
  String get selectAll => 'Pilih semua';

  @override
  String get undoPaste => 'Tempel';

  @override
  String get propertiesTab => 'Properti';

  @override
  String get layersTab => 'Lapisan';

  @override
  String get zoomOut => 'Perkecil (−)';

  @override
  String get zoomIn => 'Perbesar (+)';

  @override
  String get zoomExtentsHome => 'Zoom batas (Home)';

  @override
  String get zoomExtents => 'Zoom batas';

  @override
  String get zoomSelection => 'Zoom ke pilihan';

  @override
  String get propertiesAndLayers => 'Properti dan lapisan';

  @override
  String get fileMenu => 'File';

  @override
  String get openFile => 'Buka…';

  @override
  String get save => 'Simpan';

  @override
  String get saveAsDxf => 'Simpan sebagai DXF…';

  @override
  String get saveAsDgn => 'Simpan sebagai DGN…';

  @override
  String get addShxFonts => 'Tambahkan font…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString font ditambahkan',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Tidak ada font di antara file tersebut';

  @override
  String get language => 'Bahasa';

  @override
  String get languageSystem => 'Bawaan sistem';

  @override
  String get toolSelect => 'Pilih';

  @override
  String get toolPan => 'Geser';

  @override
  String get toolZoomWindow => 'Zoom ke kotak (Z)';

  @override
  String get toolMeasure => 'Ukur (DI)';

  @override
  String get showLineweights => 'Tampilkan ketebalan garis';

  @override
  String get darkBackground => 'Latar gelap';

  @override
  String get backgroundColors => 'Warna latar';

  @override
  String get colorTypedHint =>
      'Pilih warna, atau ketik misalnya #F5F0E1 atau 245,240,225. Gambar dan hasil cetak tidak berubah.';

  @override
  String get colorBlack => 'Hitam';

  @override
  String get colorCream => 'Krem';

  @override
  String get displayMenu => 'Tampilan';

  @override
  String get drawingInfo => 'Info gambar';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Info gambar ($countString pesan pembaca)',
      one: 'Info gambar (1 pesan pembaca)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Gambar dan modifikasi';

  @override
  String get paletteDraw => 'Gambar';

  @override
  String get paletteModify => 'Modifikasi';

  @override
  String get hintDragZoomBox => 'Seret kotak untuk zoom ke area itu';

  @override
  String get hintMeasureFirstClick =>
      'Klik titik pertama · menempel ke verteks';

  @override
  String get hintMeasureFirstTap => 'Ketuk titik pertama · menempel ke verteks';

  @override
  String get hintMeasureSecondClick => 'Klik titik kedua';

  @override
  String get hintMeasureSecondTap => 'Ketuk titik kedua';

  @override
  String get doneEsc => 'Selesai (Esc)';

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
      other: '$visibleString/$totalString lapisan',
      one: '$visibleString/1 lapisan',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString dipilih';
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
  String get statusGridTooltip => 'Tampilan grid (F7)';

  @override
  String get statusSnapTooltip => 'Snap ke grid (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Pelacakan polar, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Snap objek (F3)';

  @override
  String get statusOrthoTooltip => 'Mode ortho (F8)';

  @override
  String get typeACommand => 'Ketik perintah';

  @override
  String get typeAValue => 'Ketik nilai';

  @override
  String get valueHint => 'Nilai, x,y atau @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Versi';

  @override
  String get infoUnits => 'Satuan';

  @override
  String get infoModelEntities => 'Entitas model';

  @override
  String get infoLayers => 'Lapisan';

  @override
  String get infoBlocks => 'Blok';

  @override
  String get infoLayouts => 'Layout';

  @override
  String get infoNone => 'Tidak ada';

  @override
  String get unitsNotSet => 'Tidak diatur';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inci',
      'feet': 'Kaki',
      'miles': 'Mil',
      'millimeters': 'Milimeter',
      'centimeters': 'Sentimeter',
      'meters': 'Meter',
      'kilometers': 'Kilometer',
      'other': 'Tanpa satuan',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Terbaca tanpa masalah.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pesan pembaca ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…dan $countString lainnya';
  }

  @override
  String get noSelection => 'Tidak ada pilihan';

  @override
  String get currentLayer => 'Lapisan aktif';

  @override
  String get selectionHelp =>
      'Pilih objek untuk melihat dan mengubah propertinya. Klik untuk memilih, seret dari kiri ke kanan untuk pilihan jendela atau dari kanan ke kiri untuk pilihan silang.';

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

    return 'Semua ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Umum';

  @override
  String get sectionGeometry => 'Geometri';

  @override
  String get sectionAttributes => 'Atribut';

  @override
  String get propLayer => 'Lapisan';

  @override
  String get propColor => 'Warna';

  @override
  String get propLinetype => 'Jenis garis';

  @override
  String get propLineweight => 'Ketebalan garis';

  @override
  String get varies => '*BERVARIASI*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Awal X';

  @override
  String get propStartY => 'Awal Y';

  @override
  String get propEndX => 'Akhir X';

  @override
  String get propEndY => 'Akhir Y';

  @override
  String get propLength => 'Panjang';

  @override
  String get propAngle => 'Sudut';

  @override
  String get propCenterX => 'Pusat X';

  @override
  String get propCenterY => 'Pusat Y';

  @override
  String get propRadius => 'Jari-jari';

  @override
  String get propDiameter => 'Diameter';

  @override
  String get propCircumference => 'Keliling';

  @override
  String get propArea => 'Luas';

  @override
  String get propStartAngle => 'Sudut awal';

  @override
  String get propEndAngle => 'Sudut akhir';

  @override
  String get propArcLength => 'Panjang busur';

  @override
  String get propVertices => 'Verteks';

  @override
  String get propClosed => 'Tertutup';

  @override
  String get propGlobalWidth => 'Lebar global';

  @override
  String get propContents => 'Isi';

  @override
  String get propHeight => 'Tinggi';

  @override
  String get propRotation => 'Rotasi';

  @override
  String get propPosition => 'Posisi';

  @override
  String get propName => 'Nama';

  @override
  String get propScale => 'Skala';

  @override
  String get propScaleX => 'Skala X';

  @override
  String get propScaleY => 'Skala Y';

  @override
  String get propAttribute => 'Atribut';

  @override
  String get propTag => 'Tag';

  @override
  String get propPrompt => 'Pertanyaan';

  @override
  String get propDefault => 'Default';

  @override
  String get propInvisible => 'Tak terlihat';

  @override
  String get propConstant => 'Konstan';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Batas min';

  @override
  String get propExtentsMax => 'Batas maks';

  @override
  String get editText => 'Edit teks';

  @override
  String get editAttributes => 'Edit atribut';

  @override
  String get editDefinition => 'Edit definisi atribut';

  @override
  String hintEditingBlock(String name) {
    return 'Mengedit blok $name. Perubahan tampil di semua tempat ia dipakai.';
  }

  @override
  String get closeBlock => 'Tutup blok';

  @override
  String get attributesNeedBlock => 'Pilih dulu blok yang memiliki atribut.';

  @override
  String get editNeedsText => 'Pilih dulu sebuah teks.';

  @override
  String get cut => 'Potong';

  @override
  String get sheetMetal => 'Pelat logam';

  @override
  String get sheetNeedsOutline =>
      'Pilih garis tepi tertutup terlebih dahulu. Bentuk tertutup di dalamnya menjadi lubang.';

  @override
  String get sheetPart => 'Komponen';

  @override
  String get sheetThickness => 'Ketebalan';

  @override
  String get sheetBendRadius => 'Radius tekukan';

  @override
  String get sheetKFactor => 'Faktor K';

  @override
  String get sheetAddFlange => 'Tambah flensa';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flensa $numberString';
  }

  @override
  String get sheetDirection => 'Arah';

  @override
  String get sheetUp => 'Atas';

  @override
  String get sheetDown => 'Bawah';

  @override
  String get sheetBendOutside => 'Tekukan di luar';

  @override
  String get sheetMaterialOutside => 'Material di luar';

  @override
  String get sheetMaterialInside => 'Material di dalam';

  @override
  String get sheetStartInset => 'Jarak awal';

  @override
  String get sheetEndInset => 'Jarak akhir';

  @override
  String get sheetRelief => 'Relief tekukan';

  @override
  String get sheetReliefNone => 'Tidak ada';

  @override
  String get sheetReliefRectangular => 'Persegi panjang';

  @override
  String get sheetReliefRound => 'Membulat';

  @override
  String get sheetUnbend => 'Buka tekukan';

  @override
  String get sheetFlat => 'Datar';

  @override
  String get sheetFolded => 'Terlipat';

  @override
  String get sheetFlatPattern => 'Pola bentangan';

  @override
  String get sheetFlatSize => 'Ukuran';

  @override
  String get sheetBendTable => 'Tabel tekukan';

  @override
  String get sheetAllowance => 'Kelonggaran';

  @override
  String get sheetDeduction => 'Pengurangan';

  @override
  String get sheetProblemOverlap => 'Flensa bertumpuk pada pola bentangan.';

  @override
  String get sheetProblemHoleOutside => 'Lubang melewati tepi.';

  @override
  String get sheetProblemHoleNearBend =>
      'Lubang terlalu dekat dengan tekukan sehingga akan berubah bentuk.';

  @override
  String get sheetSquared =>
      'Dinding komponen ini bertemu dengan potongan miring menembus tebal pelat. Di sini dipotong tegak lurus, selebar sisi dalamnya.';

  @override
  String sheetCantMake(String reason) {
    return 'Tidak dapat dibuat: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Atas';

  @override
  String get sheetViewFront => 'Depan';

  @override
  String get sheetViewRight => 'Kanan';

  @override
  String get sheetOpenPart => 'Buka komponen…';

  @override
  String get sheetPlaceFlat => 'Tempatkan pola bentangan di gambar';

  @override
  String get sheetExportStl => 'Ekspor komponen terlipat (STL)…';

  @override
  String get sheetPartFileType => 'Komponen pelat logam';

  @override
  String get exportPdf => 'Ekspor sebagai PDF…';

  @override
  String get print => 'Cetak…';

  @override
  String get exportPdfTitle => 'Ekspor sebagai PDF';

  @override
  String get printTitle => 'Cetak';

  @override
  String get exportButton => 'Ekspor';

  @override
  String get printPreview => 'Pratinjau';

  @override
  String get pdfSheets => 'Lembar';

  @override
  String get pdfPaper => 'Ukuran kertas';

  @override
  String get pdfPaperFromDrawing => 'Dari gambar';

  @override
  String get pdfPaperFit => 'Gambar diskalakan agar pas dengan kertas.';

  @override
  String get pdfColors => 'Warna';

  @override
  String get pdfColorsDrawn => 'Seperti di gambar';

  @override
  String get pdfColorsGray => 'Skala abu-abu';

  @override
  String get pdfColorsBlack => 'Semua hitam';

  @override
  String get pdfFileType => 'Dokumen PDF';

  @override
  String get preparingPdf => 'Menyiapkan PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Karakter ini tidak dapat disertakan dan tampil sebagai ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Citra yang tidak disertakan: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Tidak dapat mencetak: $error';
  }

  @override
  String get sheetBase => 'Dasar';

  @override
  String get sheetAddHem => 'Tambah lipatan tepi';

  @override
  String get sheetStartMiter => 'Miter awal';

  @override
  String get sheetEndMiter => 'Miter akhir';

  @override
  String get sheetReliefWidth => 'Lebar relief';

  @override
  String get sheetReliefDepth => 'Kedalaman relief';

  @override
  String get sheetMeasure => 'Panjang dari';

  @override
  String get sheetMeasureOutside => 'Permukaan luar';

  @override
  String get sheetMeasureTangent => 'Akhir tekukan';

  @override
  String get sheetMeasureInside => 'Permukaan dalam';

  @override
  String get sheetBendOffset => 'Offset';

  @override
  String get sheetEdgeOptions => 'Opsi tepi';

  @override
  String get sheetRadiusType => 'Jenis radius';

  @override
  String get sheetRadiusInside => 'Dalam';

  @override
  String get sheetRadiusOutside => 'Luar';

  @override
  String get sheetAngleType => 'Jenis sudut';

  @override
  String get sheetAngleBend => 'Sudut tekukan';

  @override
  String get sheetAngleIncluded => 'Sudut apit';

  @override
  String get sheetBendTangent => 'Menyinggung tekukan';

  @override
  String get sheetStartExtension => 'Perpanjangan awal';

  @override
  String get sheetEndExtension => 'Perpanjangan akhir';

  @override
  String get sheetAsPart => 'Seperti komponen';

  @override
  String get sheetAddEdge => 'Tekuk tepi lain';

  @override
  String sheetHole(int number) {
    return 'Lubang $number';
  }

  @override
  String get sheetRoundHole => 'Lubang bundar';

  @override
  String get sheetRectangularHole => 'Lubang persegi panjang';

  @override
  String get sheetWidth => 'Lebar';

  @override
  String get sheetStartCorner => 'Sudut awal';

  @override
  String get sheetEndCorner => 'Sudut akhir';

  @override
  String get sheetCornerOpen => 'Terbuka';

  @override
  String get sheetCornerMeet => 'Tepi bertemu';

  @override
  String get sheetCornerCovers => 'Menutupi yang lain';

  @override
  String get sheetCornerCovered => 'Ditutupi yang lain';

  @override
  String get sheetGap => 'Celah';

  @override
  String get sheetCloseCorners => 'Tutup sudut';

  @override
  String get propWidth => 'Lebar';

  @override
  String get propViewLocked => 'Tampilan terkunci';

  @override
  String get propViewOn => 'Aktif';

  @override
  String get propFrozenLayers => 'Lapisan beku';

  @override
  String statusHidden(int count) {
    return '$count tersembunyi';
  }

  @override
  String get solids => 'Benda padat';

  @override
  String get solidAdd => 'Tambah';

  @override
  String get solidBox => 'Kotak';

  @override
  String get solidWedge => 'Baji';

  @override
  String get solidCylinder => 'Silinder';

  @override
  String get solidCone => 'Kerucut';

  @override
  String get solidSphere => 'Bola';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Ekstrusi';

  @override
  String get solidRevolution => 'Revolusi';

  @override
  String get solidExtrude => 'Ekstrusi garis tepi';

  @override
  String get solidRevolve => 'Putar garis tepi';

  @override
  String get solidOutlineHint =>
      'Untuk mengekstrusi atau memutar, pilih dahulu garis tepi tertutup di gambar. Satu garis yang ikut dipilih menjadi sumbunya.';

  @override
  String get solidTopRadius => 'Radius atas';

  @override
  String get solidTubeRadius => 'Radius tabung';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Hapus benda padat';

  @override
  String get solidOpen => 'Buka benda padat…';

  @override
  String get solidExportStep => 'Ekspor STEP…';

  @override
  String get solidExportStl => 'Ekspor STL…';

  @override
  String get solidNeedsOutline => 'Pilih garis tepi tertutup terlebih dahulu.';

  @override
  String get statusTrack => 'LACAK';

  @override
  String get statusTrackTooltip => 'Pelacakan snap objek (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Klik kanan untuk pengaturan';
  }

  @override
  String get viewportLeave => 'Kembali ke lembar';

  @override
  String get textStyles => 'Gaya teks';

  @override
  String get textStyle => 'Gaya teks';

  @override
  String get textStyleEdit => 'Edit gaya teks';

  @override
  String get propFont => 'Font';

  @override
  String get fontDefault => 'Font default';

  @override
  String get fontsOfComputer => 'Gunakan font komputer ini…';

  @override
  String get fontBold => 'Tebal';

  @override
  String get fontItalic => 'Miring';

  @override
  String get textFixedHeight => 'Tinggi tetap (0: tanya)';

  @override
  String get textWidthFactor => 'Faktor lebar';

  @override
  String get textSlant => 'Kemiringan (°)';

  @override
  String get dimStyles => 'Gaya dimensi';

  @override
  String get dimStyle => 'Gaya dimensi';

  @override
  String get dimStyleAuto => 'Otomatis';

  @override
  String get dimStyleNew => 'Gaya baru';

  @override
  String get dimStyleTaken => 'Sudah ada gaya dengan nama itu.';

  @override
  String get dimStyleEdit => 'Edit gaya dimensi';

  @override
  String get dimTextHeight => 'Tinggi teks';

  @override
  String get dimArrowSize => 'Ukuran panah';

  @override
  String get dimDecimals => 'Desimal';

  @override
  String get dimTrailingZeros => 'Tampilkan nol di akhir';

  @override
  String get dimScale => 'Skala keseluruhan';

  @override
  String get dimFactor => 'Faktor pengukuran';

  @override
  String get dimPrefix => 'Awalan';

  @override
  String get dimSuffix => 'Akhiran';

  @override
  String get dimArrowheads => 'Kepala panah';

  @override
  String get dimArrow => 'Panah';

  @override
  String get dimTick => 'Garis miring';

  @override
  String get dimTextPlace => 'Posisi teks';

  @override
  String get dimTextAbove => 'Di atas garis';

  @override
  String get dimTextInLine => 'Di dalam garis';

  @override
  String get dimTextBelow => 'Di bawah garis';

  @override
  String get dimTextTurn => 'Arah teks';

  @override
  String get dimTextAlong => 'Sepanjang garis';

  @override
  String get dimTextLevel => 'Mendatar';

  @override
  String get dimLineGap => 'Jarak dari objek';

  @override
  String get dimLinePast => 'Perpanjangan melewati garis';

  @override
  String get sheetAddJog => 'Tambah undakan';

  @override
  String sheetJog(int number) {
    return 'Undakan $number';
  }

  @override
  String get sheetJogKeeps => 'Ukuran bagian tetap';

  @override
  String get sheetJogAdds => 'Menambah ukuran bagian';

  @override
  String get sheetRoundStamp => 'Cetakan tekan bulat';

  @override
  String get sheetRectangularStamp => 'Cetakan tekan persegi panjang';

  @override
  String get sheetAddLouvre => 'Kisi';

  @override
  String sheetStamp(int number) {
    return 'Cetakan tekan $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Kisi $number';
  }

  @override
  String get sheetDepth => 'Kedalaman';

  @override
  String get sheetCornerRadius => 'Radius sudut';

  @override
  String get sheetOpenBottom => 'Dasar terbuka';

  @override
  String get sheetMakeStamp => 'Jadikan cetakan tekan';

  @override
  String get sheetDeleteForm => 'Hapus';

  @override
  String get sheetProblemFormNoRoom =>
      'Cetakan tekan, kisi, atau alur terlalu dekat dengan tepi, tekukan, lubang, atau bentuk lain.';

  @override
  String get paperPortrait => 'Potret';

  @override
  String get paperLandscape => 'Lanskap';

  @override
  String get solidUnion => 'Gabungan';

  @override
  String get solidSubtraction => 'Pengurangan';

  @override
  String get solidIntersection => 'Irisan';

  @override
  String get solidPickOther => 'Klik benda padat yang akan digabungkan.';

  @override
  String get solidPickTool => 'Klik benda padat yang akan dikurangkan.';

  @override
  String get solidSeparate => 'Pisahkan';

  @override
  String get solidPickEdges => 'Klik tepi pada tampilan terlebih dahulu.';

  @override
  String get solidRestoreEdges => 'Pulihkan tepi';

  @override
  String get view3d => 'Tampilan 3D';

  @override
  String get backToPlan => 'Kembali ke denah';

  @override
  String get viewFrom => 'Lihat dari';

  @override
  String get viewSouthwest => 'Isometrik barat daya';

  @override
  String get viewSoutheast => 'Isometrik tenggara';

  @override
  String get viewNortheast => 'Isometrik timur laut';

  @override
  String get viewNorthwest => 'Isometrik barat laut';

  @override
  String get viewBottom => 'Bawah';

  @override
  String get viewBack => 'Belakang';

  @override
  String get viewLeft => 'Kiri';

  @override
  String get styleWireframe => 'Rangka kawat';

  @override
  String get styleHidden => 'Garis tersembunyi';

  @override
  String get styleShaded => 'Berbayang';

  @override
  String get styleShadedWithEdges => 'Berbayang dengan tepi';

  @override
  String get importPdf => 'Impor PDF…';

  @override
  String get importPdfAsDrawing => 'Impor sebagai gambar…';

  @override
  String get importPdfTitle => 'Impor PDF';

  @override
  String get importButton => 'Impor';

  @override
  String get importPdfPages => 'Halaman';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Halaman ini ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Semua $countString halaman';
  }

  @override
  String get importPdfScale => 'Skala';

  @override
  String get importPdfScaleHelp =>
      'Skala yang tercetak di lembar, agar panjang sesuai ukuran sebenarnya.';

  @override
  String get importPdfScaleFound => 'Ditemukan di PDF.';

  @override
  String get importPdfInto => 'Impor ke';

  @override
  String get importPdfInclude => 'Sertakan';

  @override
  String get importPdfText => 'Teks';

  @override
  String get importPdfFills => 'Area terisi';

  @override
  String get importPdfPictures => 'Citra';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objek diimpor dari $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Ini hasil pindai atau citra, jadi garisnya tidak bisa diedit satu per satu.';

  @override
  String importPdfLeftOut(String items) {
    return 'Tidak disertakan: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Tidak ada yang bisa diimpor di $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name dilindungi kata sandi sehingga tidak dapat dibuka';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Citra dari PDF ini tidak ada di file: $files';
  }

  @override
  String get sketch => 'Sketsa';

  @override
  String get sketchEdit => 'Edit sketsa';

  @override
  String get sketchFinish => 'Selesai';

  @override
  String get sketchConflict =>
      'Itu tidak bisa berlaku bersama batasan dan dimensi lainnya.';

  @override
  String get sketchNeedless =>
      'Sketsa sudah memenuhinya, jadi tidak diperlukan.';

  @override
  String get sketchHintSelect =>
      'Klik garis dan titik untuk memberi batasan, atau seret. Shift menambah pilihan.';

  @override
  String get sketchHintLine =>
      'Klik awal dan akhir setiap garis. Esc untuk berhenti.';

  @override
  String get sketchHintRectangle => 'Klik dua sudut yang berseberangan.';

  @override
  String get sketchHintCircle => 'Klik pusat, lalu satu titik pada lingkaran.';

  @override
  String get sketchHintArc =>
      'Klik kedua ujung busur, lalu satu titik padanya.';

  @override
  String get sketchHintFillet =>
      'Klik sudut di antara dua garis untuk membulatkannya.';

  @override
  String get sketchHintDimension =>
      'Klik garis, lingkaran, atau dua objek, lalu tempat dimensinya.';

  @override
  String get sketchCoincident => 'Berimpit';

  @override
  String get sketchParallel => 'Sejajar';

  @override
  String get sketchCollinear => 'Segaris';

  @override
  String get sketchEqual => 'Sama';

  @override
  String get sketchSymmetric => 'Simetris';

  @override
  String get sketchConcentric => 'Konsentris';

  @override
  String get sketchFixed => 'Tetap';

  @override
  String get sketchConstruction => 'Konstruksi';

  @override
  String get sketchConstraints => 'Batasan';

  @override
  String get sketchPickFirst =>
      'Pilih garis, lingkaran, atau titik untuk memberi batasan.';

  @override
  String get sketchDimensions => 'Dimensi';

  @override
  String get sketchDefined => 'Terdefinisi penuh';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ukuran atau posisi masih bebas',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Paskan ke kertas';

  @override
  String get pdfScaleHelp =>
      'Untuk model. Layout tetap memakai skalanya sendiri.';

  @override
  String get pdfCutOff =>
      'Pada skala ini gambar lebih besar dari kertas, jadi tepinya terpotong.';

  @override
  String get pdfArea => 'Bagian model';

  @override
  String get pdfAreaAll => 'Semuanya';

  @override
  String get pdfAreaView => 'Yang tampak di jendela';

  @override
  String get workshopDrawing => 'Gambar kerja';

  @override
  String get workshopDrawingMenu => 'Buat gambar kerja…';

  @override
  String get workshopTitle => 'Judul';

  @override
  String get workshopNumber => 'Nomor gambar';

  @override
  String get workshopRevision => 'Revisi';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Penyelesaian permukaan';

  @override
  String get workshopDrawnBy => 'Digambar oleh';

  @override
  String get workshopDate => 'Tanggal';

  @override
  String get workshopHidden => 'Garis tersembunyi';

  @override
  String get workshopTangent => 'Garis awal tekukan';

  @override
  String get workshopSection => 'Tampak potongan';

  @override
  String workshopSectionName(String letters) {
    return 'Potongan $letters';
  }

  @override
  String get workshopIsometric => 'Isometrik';

  @override
  String get workshopBend => 'Tekukan';

  @override
  String get workshopSheet => 'Lembar';

  @override
  String get sketchHintTrim =>
      'Klik bagian garis, busur, atau lingkaran yang akan dipotong.';

  @override
  String get viewPerspective => 'Perspektif';

  @override
  String get sketchHintNew =>
      'Gambar garis tepi tertutup untuk pelat, atau tampak samping terbuka dari part yang akan ditekuk.';

  @override
  String get sheetProfile => 'Profil';

  @override
  String get sheetEditProfile => 'Edit profil';

  @override
  String get sheetProfileFlip => 'Pelat di sisi lain garis';

  @override
  String get sheetProfileDrives => 'Profil menentukan panjang dan tekukannya.';

  @override
  String get assembly => 'Rakitan';

  @override
  String assemblyPart(int number) {
    return 'Komponen $number';
  }

  @override
  String get assemblyNoParts => 'Tidak ada komponen 3D dalam gambar ini.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count komponen',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Pilih';

  @override
  String get assemblyDrag => 'Seret';

  @override
  String get assemblyFit => 'Pasang';

  @override
  String get assemblySelectHint =>
      'Klik komponen untuk memilihnya. Tahan Shift untuk menambah yang lain.';

  @override
  String get assemblyDragHint =>
      'Seret komponen untuk menggesernya di sepanjang muka tempat Anda memegangnya.';

  @override
  String get assemblyFitFirst =>
      'Klik muka, lubang, atau tepi pada komponen yang akan dipindahkan.';

  @override
  String assemblyFitSecond(String part) {
    return 'Klik tempat tujuannya pada komponen lain. $part akan dipindahkan.';
  }

  @override
  String get assemblyRefused =>
      'Itu tidak bisa dilakukan bersama pemasangan sebelumnya.';

  @override
  String get assemblyDistance => 'Jarak di antaranya';

  @override
  String get assemblyFlip => 'Balik';

  @override
  String get assemblyNoneSelected => 'Tidak ada komponen dipilih';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count komponen dipilih',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Pindahkan';

  @override
  String get assemblyAngle => 'Sudut';

  @override
  String assemblyTurn(String axis) {
    return 'Putar terhadap $axis';
  }

  @override
  String get assemblyTurned => 'Putar';

  @override
  String get assemblyCopies => 'Salinan berderet';

  @override
  String get assemblyCount => 'Jumlah salinan';

  @override
  String get assemblySpacing => 'Jarak antarsalinan';

  @override
  String get assemblyCopy => 'Salin';

  @override
  String get assemblyCheck => 'Periksa';

  @override
  String get assemblyClashes => 'Periksa tabrakan';

  @override
  String get assemblyNoClash => 'Tidak ada komponen yang tumpang tindih.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pasang komponen tumpang tindih',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count komponen memiliki celah pada permukaannya, jadi hasil pemeriksaannya tidak pasti.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Kedalaman minimal $depth';
  }

  @override
  String get assemblyPartsList => 'Daftar komponen';

  @override
  String get assemblyItem => 'No.';

  @override
  String get assemblyName => 'Nama';

  @override
  String get assemblyQuantity => 'Jumlah';

  @override
  String get assemblySize => 'Ukuran keseluruhan';

  @override
  String get assemblyCopyList => 'Salin sebagai teks';

  @override
  String get lasercutMenu => 'Buat file potong laser…';

  @override
  String get lasercutFile => 'File potong laser';

  @override
  String get lasercutQuantity => 'Jumlah';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString benda padat dilewati: tidak ditekuk dari satu pelat.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Tidak ada komponen pelat logam untuk dipotong di sini. Pilih salah satu, atau buka gambar yang berisi komponen 3D.';

  @override
  String get visualStyle => 'Gaya visual';

  @override
  String get styleRealistic => 'Realistis';

  @override
  String get styleConceptual => 'Konseptual';

  @override
  String get styleShadesOfGray => 'Nuansa abu-abu';

  @override
  String get styleXRay => 'Sinar-X';

  @override
  String get styleSketchy => 'Sketsa';

  @override
  String get styleNeedsViewport => 'Pilih viewport terlebih dahulu.';

  @override
  String get editPart => 'Edit komponen';

  @override
  String get turnOffLayer => 'Matikan';

  @override
  String get sheetNewPart => 'Bagian baru';

  @override
  String get sheetHistory => 'Riwayat';

  @override
  String get sheetExport => 'Ekspor';

  @override
  String get sheetClickEdge => 'Klik tepi bagian.';

  @override
  String get sheetRename => 'Ganti nama';

  @override
  String get sheetRollBack => 'Mundur sampai sini';

  @override
  String get sheetShowWhole => 'Tampilkan seluruh bagian';

  @override
  String get sheetLeaveOut => 'Nonaktifkan';

  @override
  String get sheetPutBack => 'Aktifkan kembali';

  @override
  String get sheetFeatureMenu => 'Opsi';

  @override
  String get sheetOtherStep => 'Tidak dapat diubah di sini';

  @override
  String get snapNextPoint => 'Snap untuk titik berikutnya';

  @override
  String get copyHistory => 'Salin riwayat';

  @override
  String get solidFaceAdd => 'Tambah pada muka';

  @override
  String get solidFaceCut => 'Potong dari muka';

  @override
  String get solidPickFace =>
      'Klik muka datar untuk membuat sketsa di atasnya.';

  @override
  String get solidFaceGone =>
      'Muka tempat sketsa ini dibuat sudah tidak ada, jadi posisinya tetap.';

  @override
  String get solidSketchHint =>
      'Gambar satu atau beberapa garis luar tertutup.';

  @override
  String get closeTab => 'Tutup tab';

  @override
  String get closeOtherTabs => 'Tutup lainnya';

  @override
  String get closeTabsToRight => 'Tutup tab di sebelah kanan';

  @override
  String get closeAllTabs => 'Tutup semua';

  @override
  String get sortTabsByName => 'Urutkan tab menurut nama';

  @override
  String get viewAllTabs => 'Lihat semua tab';

  @override
  String get openTabs => 'Buka tab';

  @override
  String get tabs => 'Tab';

  @override
  String get selectTabs => 'Pilih tab';

  @override
  String get searchTabs => 'Cari tab';

  @override
  String get clearTabSearch => 'Hapus pencarian';

  @override
  String get noMatchingTabs => 'Tidak ada tab yang cocok';

  @override
  String get closeSelectedTabs => 'Tutup yang dipilih';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString terbuka';
  }

  @override
  String get saveCopies => 'Simpan salinan';

  @override
  String get saveChangesTitle => 'Simpan perubahan?';

  @override
  String get dontSave => 'Jangan simpan';

  @override
  String get saveAll => 'Simpan semua';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString dokumen memiliki perubahan yang belum disimpan.',
      one: 'Sebuah dokumen memiliki perubahan yang belum disimpan.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Tampilkan di folder';

  @override
  String get couldNotShowInFolder =>
      'Tidak dapat menampilkan file di foldernya.';

  @override
  String get sheetAddBend => 'Tambah tekukan';

  @override
  String sheetBend(int number) {
    return 'Tekukan $number';
  }

  @override
  String get sheetFromEdge => 'Jarak dari tepi';

  @override
  String get partFinishTip => 'Masukkan komponen ke gambar dan kembali';

  @override
  String get partSaveFile => 'Simpan ke file komponen…';

  @override
  String get dockLeft => 'Tambatkan di kiri';

  @override
  String get dockRight => 'Tambatkan di kanan';

  @override
  String get dockTop => 'Tambatkan di atas';

  @override
  String get dockBottom => 'Tambatkan di bawah';

  @override
  String get dockFloat => 'Ambangkan';

  @override
  String get dockCollapse => 'Ciutkan';

  @override
  String get dockExpand => 'Luaskan';

  @override
  String get dockReset => 'Atur ulang tata letak panel';

  @override
  String get panels => 'Panel';

  @override
  String get commandLinePanel => 'Baris perintah';

  @override
  String get solidThroughAll => 'Tembus semua';

  @override
  String get assemblyFits => 'Pemasangan';

  @override
  String get assemblyRemoveFit => 'Lepas pemasangan';

  @override
  String get assemblyFixed => 'Tetap di tempat';

  @override
  String get photoTitle => 'Jiplak foto';

  @override
  String get photoSheet => 'Lembar penanda';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint => 'Cetak lembar penanda dengan ukuran penuh.';

  @override
  String get photoStepLay =>
      'Letakkan komponen rata di antara kotak, dengan cahaya lembut dari segala arah. Bayangan tajam menggeser tepi.';

  @override
  String get photoStepTake =>
      'Ambil foto dari atas, dengan semua kotak terlihat.';

  @override
  String get photoRulerAcross => 'Penggaris, mendatar';

  @override
  String get photoRulerDown => 'Penggaris, menurun';

  @override
  String get photoRulerHelp =>
      'Printer jarang menjaga ukuran. Ukur dua garis yang tercetak dan masukkan angka pada penggaris.';

  @override
  String get photoEdge => 'Kegelapan tepi';

  @override
  String get photoRound => 'Bulatkan ukuran ke';

  @override
  String get photoLeaveOut => 'Klik lubang untuk mengabaikannya.';

  @override
  String get photoMakePart => 'Buat komponen pelat';

  @override
  String get photoPlace => 'Tambahkan ke gambar';

  @override
  String get photoUnreadable =>
      'Gambar ini tidak dapat dibuka di sini. Coba JPEG atau PNG.';

  @override
  String get photoNoSheet =>
      'Lembar penanda tidak ditemukan. Sedikitnya empat kotak harus tajam dan terlihat penuh.';

  @override
  String get photoNotFlat =>
      'Kotak-kotaknya tidak sejajar. Ratakan lembar dan ambil foto lagi.';

  @override
  String get photoNoPart =>
      'Tidak ada komponen di lembar. Coba ubah kegelapan tepi.';

  @override
  String get photoCutOff =>
      'Komponen menutupi kotak. Gunakan lembar lebih besar atau pindahkan komponen ke tengah.';

  @override
  String sheetCut(int number) {
    return 'Potongan $number';
  }

  @override
  String get scanOpen => 'Buka';

  @override
  String get scanUnits => 'Satuan dalam file';

  @override
  String get scanUp => 'Atas';

  @override
  String scanSize(String size) {
    return 'Ukuran: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString titik',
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
      other: '$countString segitiga',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Titiknya terlalu banyak, jadi hanya 1 dari $countString yang ditampilkan.';
  }

  @override
  String get scanCompressed =>
      'Pindaian LAZ terkompresi tidak dapat dibuka. Ekspor sebagai LAS.';

  @override
  String get scanEmpty => 'Tidak ada titik di dalamnya.';

  @override
  String get scanUnreadable =>
      'File rusak atau bukan jenis pindaian yang dikenal DartCAD.';

  @override
  String scanKeepBeside(String files) {
    return 'Simpan pindaian ini di folder yang sama dengan gambar: $files';
  }

  @override
  String get ribbonHome => 'Beranda';

  @override
  String get ribbonInsert => 'Sisipkan';

  @override
  String get ribbonAnnotate => 'Anotasi';

  @override
  String get ribbonView => 'Tampilan';

  @override
  String get ribbonOutput => 'Keluaran';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Editor blok';

  @override
  String get ribbonCollapse => 'Ciutkan pita';

  @override
  String get ribbonExpand => 'Luaskan pita';

  @override
  String get ribbonSelection => 'Seleksi';

  @override
  String get ribbonUtilities => 'Utilitas';

  @override
  String get ribbonClipboard => 'Papan klip';

  @override
  String get ribbonMarkup => 'Markah';

  @override
  String get ribbonCombine => 'Gabungkan';

  @override
  String get ribbonEdges => 'Tepi';

  @override
  String get ribbonNavigate => 'Navigasi';

  @override
  String get ribbonViews2d => 'Tampak 2D';

  @override
  String get ribbonViewports => 'Viewport';

  @override
  String get toolPolarArray => 'Larik polar';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Sejajar';

  @override
  String get toolDimOrdinate => 'Ordinat';

  @override
  String get toolDimContinue => 'Lanjutkan';

  @override
  String get toolDimBaseline => 'Garis dasar';

  @override
  String get toolLayerIsolate => 'Isolasi lapisan';

  @override
  String get toolLayerRestore => 'Pulihkan lapisan';

  @override
  String get toolLayerOff => 'Matikan lapisan';

  @override
  String get toolCopyClip => 'Salin ke papan klip';

  @override
  String get toolList => 'Daftar';

  @override
  String get toolCoordinates => 'Koordinat';

  @override
  String get toolCalculator => 'Kalkulator';

  @override
  String get toolFind => 'Cari';

  @override
  String get toolNewLayout => 'Layout baru';

  @override
  String get toolModelSpace => 'Model di viewport';

  @override
  String get toolFilletEdge => 'Fillet tepi';

  @override
  String get toolChamferEdge => 'Chamfer tepi';

  @override
  String get ribbonBends => 'Tekukan';

  @override
  String get ribbonCutouts => 'Lubang dan cetakan';

  @override
  String get ribbonCustomize => 'Sesuaikan pita';

  @override
  String get ribbonCustomizeHint =>
      'Seret alat dan bagian ke tempat yang diinginkan, atau klik dua kali alat untuk menambahkannya.';

  @override
  String get ribbonFindTool => 'Cari alat';

  @override
  String get ribbonAdd => 'Tambahkan ke pita';

  @override
  String get ribbonRemove => 'Hapus dari pita';

  @override
  String get ribbonLarge => 'Tombol besar';

  @override
  String get ribbonMoveUp => 'Pindah ke atas';

  @override
  String get ribbonMoveDown => 'Pindah ke bawah';

  @override
  String get ribbonNewTab => 'Tab baru';

  @override
  String get ribbonNewGroup => 'Bagian baru';

  @override
  String get ribbonShowTab => 'Tampilkan tab ini';

  @override
  String get ribbonHideTab => 'Sembunyikan tab ini';

  @override
  String get ribbonReset => 'Kembalikan ke standar';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get sheetAddBead => 'Alur';

  @override
  String sheetBead(int number) {
    return 'Alur $number';
  }

  @override
  String get sheetSection => 'Penampang';

  @override
  String get sheetSectionRound => 'Bulat';

  @override
  String get sheetSectionFlat => 'Dasar rata';

  @override
  String get sheetSectionV => 'Bentuk V';

  @override
  String get moveToNewWindow => 'Pindahkan ke jendela baru';

  @override
  String get newWindow => 'Jendela baru';

  @override
  String get newView => 'Tampilan baru gambar ini';

  @override
  String partEditing(String name) {
    return 'Mengedit $name';
  }

  @override
  String get paperTitle => 'Jiplak gambar';

  @override
  String get paperStepTake =>
      'Buka hasil pindai, atau foto dari atas yang memuat keempat sudut kertas.';

  @override
  String get paperStepSize =>
      'Pilih ukuran kertas, atau masukkan panjang sebenarnya dari satu garis.';

  @override
  String get paperOther => 'Lainnya';

  @override
  String get paperCorners => 'Pindahkan sudut';

  @override
  String get paperUseCorners => 'Gunakan sudut ini';

  @override
  String get paperCornersHelp =>
      'Seret setiap pegangan ke dekat sudut kertas. Lalu pegangan menempel ke tepi kertas.';

  @override
  String get paperSmooth => 'Haluskan garis goyah';

  @override
  String get paperLetters => 'Pertahankan huruf';

  @override
  String get paperLength => 'Panjang';

  @override
  String get paperDiameter => 'Diameter';

  @override
  String get paperRadius => 'Radius';

  @override
  String get paperSizeHelp =>
      'Klik sebuah garis dan masukkan panjang sebenarnya untuk menentukan skala.';

  @override
  String get paperNoLines =>
      'Tidak ada garis yang ditemukan. Coba ubah kegelapan tepi.';

  @override
  String get sheetAddStiffener => 'Penguat';

  @override
  String sheetStiffener(int number) {
    return 'Penguat $number';
  }

  @override
  String get sheetAlongBend => 'Jarak sepanjang tekukan';

  @override
  String get sheetStiffenerLength => 'Panjang tiap sisi';

  @override
  String get ribbonModify3d => 'Ubah dalam 3D';

  @override
  String get ribbonRotateAxis => 'Putar terhadap garis';

  @override
  String get namedSizes => 'Ukuran bernama';

  @override
  String get namedSizesHint =>
      'Ukuran bisa berupa angka, nama, atau rumus, misalnya width / 2 - 1.5. Ubah di sini dan semua yang memakainya ikut berubah.';

  @override
  String get namedSizesFormula => 'Ukuran atau rumus';

  @override
  String get namedSizesValue => 'Nilai';

  @override
  String get sheetBendRule => 'Bentangkan menurut';

  @override
  String get sheetOtherBends => 'Tekukan lain';

  @override
  String sheetEditBendTable(int count) {
    return 'Edit tabel tekukan ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Tekukan yang tidak ada di tabel: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Tekukan yang diukur untuk tiap ketebalan, radius dalam, dan sudut. Radius dan sudut di antaranya dihitung.';

  @override
  String get importCsv => 'Impor CSV…';

  @override
  String get exportCsv => 'Ekspor CSV…';

  @override
  String get sheetBendTableColumns =>
      'Baris pertama harus menyebut kolom: Thickness, Radius, Angle, dan K-factor, Allowance, atau Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Baris $line bukan tekukan.';
  }

  @override
  String get history3d => 'Komponen dan riwayat';

  @override
  String get historyFilterHint => 'Filter komponen dan langkah';

  @override
  String get historyNone => 'Gambar ini tidak memiliki komponen 3D.';

  @override
  String get historyNoMatch => 'Tidak ada komponen atau langkah yang cocok.';

  @override
  String get historyEditPart => 'Edit komponen';

  @override
  String get historyHide => 'Sembunyikan';

  @override
  String get historyShow => 'Tampilkan';

  @override
  String get scanAdd => 'Tambah pindaian 3D';

  @override
  String get scanFileType => 'Pindaian 3D';

  @override
  String get ribbonScans => 'Pindaian 3D';

  @override
  String get agents => 'Agen AI (MCP)';

  @override
  String get agentsAllow => 'Izinkan agen di komputer ini memakai DartCAD';

  @override
  String get agentsAbout =>
      'Hanya program di komputer ini yang memiliki kunci yang dapat terhubung. DartCAD bertanya kepada Anda sebelum agen mengganti file.';

  @override
  String get agentsConnect =>
      'Untuk menghubungkan Claude Code, jalankan ini sekali di terminal:';

  @override
  String get agentsCopy => 'Salin perintah';

  @override
  String get agentsNewKey => 'Kunci baru';

  @override
  String agentsFailed(String error) {
    return 'Agen tidak dapat terhubung: $error';
  }

  @override
  String get agentsReplaceTitle => 'Izinkan agen mengganti file ini?';

  @override
  String agentsReplaceBody(String path) {
    return 'Agen ingin menimpa $path. Isi file saat ini akan hilang.';
  }

  @override
  String get viewportOtherView => 'Tampilan lain';

  @override
  String get viewportCurrentView => 'Tampilan 3D saat ini';

  @override
  String get viewportsFilter => 'Cari viewport';

  @override
  String get viewportsNone => 'Tata letak ini belum memiliki viewport.';

  @override
  String get viewportsNoMatch => 'Tidak ada viewport yang cocok.';

  @override
  String get viewportsOnLayout => 'Buka tata letak untuk melihat viewportnya.';

  @override
  String get viewportShowAll => 'Tampilkan seluruh model';

  @override
  String get viewportWorkInside => 'Bekerja di dalamnya';

  @override
  String get solidSlant => 'Kemiringan';

  @override
  String get solidSlantDirection => 'Arah kemiringan';

  @override
  String get solidSmooth => 'Sisi halus';

  @override
  String get solidSquareStart => 'Tegak lurus di bawah';

  @override
  String get solidSquareEnd => 'Tegak lurus di atas';

  @override
  String get stepAdd => 'Tambahkan file STEP/IGES/SAT';

  @override
  String get stepFileType => 'File STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Sudah ada blok dengan nama itu.';

  @override
  String get blocksFilter => 'Cari blok';

  @override
  String get blocksNoMatch => 'Tidak ada blok yang cocok.';

  @override
  String get blockOptions => 'Opsi blok';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ditempatkan $count kali dalam gambar',
      zero: 'Tidak dipakai dalam gambar',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Sudut per tekukan pada busur (°)';

  @override
  String get sheetShellSeam => 'Sambungan menghadap (°)';

  @override
  String get sheetShellOutside => 'Garis tepi adalah sisi luar';

  @override
  String get linksTitle => 'Referensi eksternal';

  @override
  String get linksReload => 'Muat ulang semua';

  @override
  String get linkOpen => 'Buka file';

  @override
  String get linkFind => 'Cari file…';

  @override
  String get linkBind => 'Jadikan bagian gambar ini';

  @override
  String get linkChanged => 'File telah berubah';

  @override
  String get linkMissing => 'File tidak ditemukan';

  @override
  String get linkOutside =>
      'Di folder yang belum pernah dibuka: gunakan Cari file';

  @override
  String get linkUnreadable => 'File tidak dapat dibaca';

  @override
  String linksChanged(String names) {
    return 'File yang berubah: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Dimuat ulang: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'File referensi tidak dimuat: $names';
  }

  @override
  String get linksShow => 'Tampilkan';

  @override
  String get linkSelf => 'Gambar tidak dapat menampilkan dirinya sendiri.';

  @override
  String get chamferBy => 'Ukuran menurut';

  @override
  String get chamferEqual => 'Jarak sama';

  @override
  String get chamferTwo => 'Dua jarak';

  @override
  String get chamferAngle => 'Jarak dan sudut';

  @override
  String get chamferSwap => 'Tukar sisi';

  @override
  String get chamferSecond => 'Jarak kedua';

  @override
  String get toolThread => 'Ulir';

  @override
  String get threadSize => 'Ukuran ulir';

  @override
  String get threadPitch => 'Jarak ulir';

  @override
  String get threadWhole => 'Seluruh panjang';

  @override
  String get threadRemove => 'Hapus ulir';

  @override
  String get devTools => 'Alat pengembang';

  @override
  String sheetBody(int number) {
    return 'Solid gabungan $number';
  }

  @override
  String get threadNone => 'Tidak ada';

  @override
  String get solidPulled => 'Muka ditarik';

  @override
  String get solidPushed => 'Muka didorong';

  @override
  String get cutViewOff => 'Berhenti memotong';

  @override
  String get shellRemove => 'Isi kembali';

  @override
  String get propDensity => 'Massa jenis (g/cm³)';

  @override
  String get propWeight => 'Berat (kg)';

  @override
  String get crashTitle => 'DartCAD berhenti tiba-tiba terakhir kali digunakan';

  @override
  String get crashQuestion =>
      'Kirim laporan ini untuk membantu memperbaiki masalah? Hanya informasi berikut yang akan dikirim.';

  @override
  String get crashSend => 'Kirim';

  @override
  String get crashDecline => 'Jangan kirim';

  @override
  String get crashSent => 'Laporan terkirim';

  @override
  String get crashFailure =>
      'Laporan tidak dapat dikirim. Periksa koneksi Anda dan coba lagi.';

  @override
  String get privacyPolicy => 'Kebijakan privasi';

  @override
  String get crashWebTitle =>
      'Terjadi kesalahan saat terakhir kali Anda menggunakan DartCAD';

  @override
  String get saveAsDwg => 'Simpan sebagai DWG…';

  @override
  String get dwgCheckFile =>
      'Menyimpan sebagai DWG adalah fitur baru. Periksa salinan di program CAD tujuan sebelum menggunakannya.';

  @override
  String get dwgInUse => 'File ini terbuka';

  @override
  String get dwgChooseAnother => 'Pilih nama lain';

  @override
  String get dwgTransparency =>
      'Objek dan lapisan yang kehilangan transparansi';

  @override
  String get dwgClip => 'Batas pemotongan';

  @override
  String get dwgLinks => 'Tautan antarobjek';

  @override
  String get dwgPartEdits =>
      'Salinan tidak akan memuat semua perubahan komponen.';

  @override
  String get dwgOtherData =>
      'Data dari program lain yang tidak ditampilkan DartCAD';

  @override
  String get dwgCopyTitle => 'Simpan salinan DWG?';

  @override
  String get dwgNearestColor =>
      'Warna yang diubah ke warna terdekat dari 255 warna standar';

  @override
  String get dwgRenamed => 'Item yang diganti namanya';

  @override
  String get dwgViewportLayers => 'Pengaturan lapisan viewport';

  @override
  String get dwgSolidEdges => 'Objek padat 3D yang hanya disimpan rusuknya';

  @override
  String get dwgSolidFaces => 'Sisi objek padat 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Jalur referensi ini tidak dapat diverifikasi dalam salinan\n$names';
  }
}
