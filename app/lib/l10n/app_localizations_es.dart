// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Visualice y edite dibujos DWG, DXF y DGN';

  @override
  String get openDrawing => 'Abrir dibujo';

  @override
  String get newDrawing => 'Nuevo dibujo';

  @override
  String get sampleModel => 'Modelo de ejemplo';

  @override
  String dropHint(String shortcut) {
    return 'o suelte un archivo aquí · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 y V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recientes';

  @override
  String get clearRecent => 'Borrar';

  @override
  String get removeFromList => 'Quitar de la lista';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'Aceptar';

  @override
  String get close => 'Cerrar';

  @override
  String get discardTitle => '¿Descartar los cambios?';

  @override
  String discardBody(String name) {
    return '$name tiene cambios sin guardar.';
  }

  @override
  String get discard => 'Descartar';

  @override
  String overwriteTitle(String name) {
    return '¿Sobrescribir $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Se eliminará del archivo: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Se guardará simplificado: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Algunas partes de este archivo no se pudieron leer y se perderán.';

  @override
  String dgnUnsaved(String items) {
    return 'Cambios que no se pueden guardar como DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Guardar como DGN es una función nueva. Compruebe el archivo guardado en MicroStation antes de confiar en él.';

  @override
  String get saveCopy => 'Guardar una copia…';

  @override
  String get overwrite => 'Sobrescribir';

  @override
  String get untitled => 'Sin título';

  @override
  String get drawing => 'Dibujo';

  @override
  String get dxfFileType => 'Dibujo DXF';

  @override
  String get dgnFileType => 'Dibujo DGN';

  @override
  String get drawingsFileType => 'Dibujos';

  @override
  String couldNotSave(String name, String error) {
    return 'No se pudo guardar $name: $error';
  }

  @override
  String saved(String name) {
    return '$name guardado';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'No se pudo abrir el selector de archivos: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'No se pudo leer $name. Puede que se haya movido o eliminado.';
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
          'No se pudieron leer partes de este dibujo ($countString errores). Consulte la información del dibujo.',
      one: 'No se pudieron leer partes de este dibujo (1 error). Consulte la información del dibujo.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'No es un archivo DWG, DXF, DGN, STEP, IGES, SAT ni PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'No se pudo leer $name: $error';
  }

  @override
  String opening(String name) {
    return 'Abriendo $name…';
  }

  @override
  String get dropToOpen =>
      'Suelte un archivo DWG, DXF, DGN, STEP, IGES, SAT o PDF para abrirlo';

  @override
  String get info => 'Info.';

  @override
  String get dismiss => 'Cerrar';

  @override
  String repeatCommand(String command) {
    return 'Repetir $command';
  }

  @override
  String get undo => 'Deshacer';

  @override
  String undoNamed(String label) {
    return 'Deshacer $label';
  }

  @override
  String get redo => 'Rehacer';

  @override
  String redoNamed(String label) {
    return 'Rehacer $label';
  }

  @override
  String get deselectAll => 'Anular selección';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get undoPaste => 'Pegar';

  @override
  String get propertiesTab => 'Propiedades';

  @override
  String get layersTab => 'Capas';

  @override
  String get zoomOut => 'Alejar (−)';

  @override
  String get zoomIn => 'Acercar (+)';

  @override
  String get zoomExtentsHome => 'Zoom extensión (Home)';

  @override
  String get zoomExtents => 'Zoom extensión';

  @override
  String get zoomSelection => 'Zoom a la selección';

  @override
  String get propertiesAndLayers => 'Propiedades y capas';

  @override
  String get fileMenu => 'Archivo';

  @override
  String get openFile => 'Abrir…';

  @override
  String get save => 'Guardar';

  @override
  String get saveAsDxf => 'Guardar como DXF…';

  @override
  String get saveAsDgn => 'Guardar como DGN…';

  @override
  String get addShxFonts => 'Añadir fuentes…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fuentes añadidas',
      one: '1 fuente añadida',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Ninguno de esos archivos es una fuente';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get toolSelect => 'Seleccionar';

  @override
  String get toolPan => 'Encuadre';

  @override
  String get toolZoomWindow => 'Zoom ventana (Z)';

  @override
  String get toolMeasure => 'Medir (DI)';

  @override
  String get showLineweights => 'Mostrar grosores de línea';

  @override
  String get darkBackground => 'Fondo oscuro';

  @override
  String get backgroundColors => 'Colores de fondo';

  @override
  String get colorTypedHint =>
      'Elija un color o escriba uno, como #F5F0E1 o 245,240,225. Los dibujos y las impresiones no cambian.';

  @override
  String get colorBlack => 'Negro';

  @override
  String get colorCream => 'Crema';

  @override
  String get displayMenu => 'Visualización';

  @override
  String get drawingInfo => 'Información del dibujo';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Información del dibujo ($countString mensajes de lectura)',
      one: 'Información del dibujo (1 mensaje de lectura)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Dibujo y modificación';

  @override
  String get paletteDraw => 'Dibujo';

  @override
  String get paletteModify => 'Modificar';

  @override
  String get hintDragZoomBox => 'Arrastre un rectángulo para ampliarlo';

  @override
  String get hintMeasureFirstClick =>
      'Haga clic en el primer punto · se ajusta a los vértices';

  @override
  String get hintMeasureFirstTap =>
      'Toque el primer punto · se ajusta a los vértices';

  @override
  String get hintMeasureSecondClick => 'Haga clic en el segundo punto';

  @override
  String get hintMeasureSecondTap => 'Toque el segundo punto';

  @override
  String get doneEsc => 'Terminar (Esc)';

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
      other: '$visibleString/$totalString capas',
      one: '$visibleString/1 capa',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString seleccionados';
  }

  @override
  String get statusGrid => 'REJILLA';

  @override
  String get statusSnap => 'FORZC';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'REFENT';

  @override
  String get statusOrtho => 'ORTO';

  @override
  String get statusGridTooltip => 'Mostrar rejilla (F7)';

  @override
  String get statusSnapTooltip => 'Forzcursor a la rejilla (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Rastreo polar, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Referencia a objetos (F3)';

  @override
  String get statusOrthoTooltip => 'Modo Orto (F8)';

  @override
  String get typeACommand => 'Escriba un comando';

  @override
  String get typeAValue => 'Escriba un valor';

  @override
  String get valueHint => 'Valor, x,y o @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Formato';

  @override
  String get infoVersion => 'Versión';

  @override
  String get infoUnits => 'Unidades';

  @override
  String get infoModelEntities => 'Entidades del modelo';

  @override
  String get infoLayers => 'Capas';

  @override
  String get infoBlocks => 'Bloques';

  @override
  String get infoLayouts => 'Presentaciones';

  @override
  String get infoNone => 'Ninguna';

  @override
  String get unitsNotSet => 'Sin definir';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Pulgadas',
      'feet': 'Pies',
      'miles': 'Millas',
      'millimeters': 'Milímetros',
      'centimeters': 'Centímetros',
      'meters': 'Metros',
      'kilometers': 'Kilómetros',
      'other': 'Sin unidad',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Leído sin problemas.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mensajes de lectura ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…y $countString más';
  }

  @override
  String get noSelection => 'Sin selección';

  @override
  String get currentLayer => 'Capa actual';

  @override
  String get selectionHelp =>
      'Designe objetos para ver y cambiar sus propiedades. Haga clic para designar, arrastre de izquierda a derecha para una ventana o de derecha a izquierda para una captura.';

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

    return 'Todo ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'General';

  @override
  String get sectionGeometry => 'Geometría';

  @override
  String get sectionAttributes => 'Atributos';

  @override
  String get propLayer => 'Capa';

  @override
  String get propColor => 'Color';

  @override
  String get propLinetype => 'Tipo de línea';

  @override
  String get propLineweight => 'Grosor de línea';

  @override
  String get varies => '*VARÍA*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Inicio X';

  @override
  String get propStartY => 'Inicio Y';

  @override
  String get propEndX => 'Fin X';

  @override
  String get propEndY => 'Fin Y';

  @override
  String get propLength => 'Longitud';

  @override
  String get propAngle => 'Ángulo';

  @override
  String get propCenterX => 'Centro X';

  @override
  String get propCenterY => 'Centro Y';

  @override
  String get propRadius => 'Radio';

  @override
  String get propDiameter => 'Diámetro';

  @override
  String get propCircumference => 'Circunferencia';

  @override
  String get propArea => 'Área';

  @override
  String get propStartAngle => 'Ángulo inicial';

  @override
  String get propEndAngle => 'Ángulo final';

  @override
  String get propArcLength => 'Longitud de arco';

  @override
  String get propVertices => 'Vértices';

  @override
  String get propClosed => 'Cerrada';

  @override
  String get propGlobalWidth => 'Grosor global';

  @override
  String get propContents => 'Contenido';

  @override
  String get propHeight => 'Altura';

  @override
  String get propRotation => 'Rotación';

  @override
  String get propPosition => 'Posición';

  @override
  String get propName => 'Nombre';

  @override
  String get propScale => 'Escala';

  @override
  String get propScaleX => 'Escala X';

  @override
  String get propScaleY => 'Escala Y';

  @override
  String get propAttribute => 'Atributo';

  @override
  String get propTag => 'Etiqueta';

  @override
  String get propPrompt => 'Solicitud';

  @override
  String get propDefault => 'Valor por defecto';

  @override
  String get propInvisible => 'Invisible';

  @override
  String get propConstant => 'Constante';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Extensión mín.';

  @override
  String get propExtentsMax => 'Extensión máx.';

  @override
  String get editText => 'Editar texto';

  @override
  String get editAttributes => 'Editar atributos';

  @override
  String get editDefinition => 'Editar definición de atributo';

  @override
  String hintEditingBlock(String name) {
    return 'Editando el bloque $name. Los cambios se ven en todos los lugares donde aparece.';
  }

  @override
  String get closeBlock => 'Cerrar bloque';

  @override
  String get attributesNeedBlock =>
      'Seleccione primero un bloque que tenga atributos.';

  @override
  String get editNeedsText => 'Seleccione primero un texto.';

  @override
  String get cut => 'Cortar';

  @override
  String get sheetMetal => 'Chapa metálica';

  @override
  String get sheetNeedsOutline =>
      'Seleccione primero un contorno cerrado. Las formas cerradas en su interior serán agujeros.';

  @override
  String get sheetPart => 'Pieza';

  @override
  String get sheetThickness => 'Espesor';

  @override
  String get sheetBendRadius => 'Radio de plegado';

  @override
  String get sheetKFactor => 'Factor K';

  @override
  String get sheetAddFlange => 'Añadir pestaña';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Pestaña $numberString';
  }

  @override
  String get sheetDirection => 'Dirección';

  @override
  String get sheetUp => 'Arriba';

  @override
  String get sheetDown => 'Abajo';

  @override
  String get sheetBendOutside => 'Pliegue exterior';

  @override
  String get sheetMaterialOutside => 'Material exterior';

  @override
  String get sheetMaterialInside => 'Material interior';

  @override
  String get sheetStartInset => 'Margen inicial';

  @override
  String get sheetEndInset => 'Margen final';

  @override
  String get sheetRelief => 'Desahogo de pliegue';

  @override
  String get sheetReliefNone => 'Ninguno';

  @override
  String get sheetReliefRectangular => 'Rectangular';

  @override
  String get sheetReliefRound => 'Redondeado';

  @override
  String get sheetUnbend => 'Desplegar';

  @override
  String get sheetFlat => 'Plano';

  @override
  String get sheetFolded => 'Plegado';

  @override
  String get sheetFlatPattern => 'Desarrollo';

  @override
  String get sheetFlatSize => 'Tamaño';

  @override
  String get sheetBendTable => 'Tabla de pliegues';

  @override
  String get sheetAllowance => 'Tolerancia';

  @override
  String get sheetDeduction => 'Deducción';

  @override
  String get sheetProblemOverlap =>
      'Las pestañas se superponen en el desarrollo.';

  @override
  String get sheetProblemHoleOutside => 'Un agujero sobrepasa el borde.';

  @override
  String get sheetProblemHoleNearBend =>
      'Un agujero está tan cerca de un pliegue que se deformará.';

  @override
  String get sheetSquared =>
      'Las paredes de esta pieza se unen con un corte inclinado a través de la chapa. Aquí el corte es recto, con el ancho de su lado interior.';

  @override
  String sheetCantMake(String reason) {
    return 'No se puede fabricar: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Superior';

  @override
  String get sheetViewFront => 'Frontal';

  @override
  String get sheetViewRight => 'Derecha';

  @override
  String get sheetOpenPart => 'Abrir pieza…';

  @override
  String get sheetPlaceFlat => 'Insertar desarrollo en el dibujo';

  @override
  String get sheetExportStl => 'Exportar pieza plegada (STL)…';

  @override
  String get sheetPartFileType => 'Piezas de chapa';

  @override
  String get exportPdf => 'Exportar como PDF…';

  @override
  String get print => 'Imprimir…';

  @override
  String get exportPdfTitle => 'Exportar como PDF';

  @override
  String get printTitle => 'Imprimir';

  @override
  String get exportButton => 'Exportar';

  @override
  String get printPreview => 'Vista previa';

  @override
  String get pdfSheets => 'Planos';

  @override
  String get pdfPaper => 'Tamaño de papel';

  @override
  String get pdfPaperFromDrawing => 'Del dibujo';

  @override
  String get pdfPaperFit => 'El dibujo se ajusta al tamaño del papel.';

  @override
  String get pdfColors => 'Colores';

  @override
  String get pdfColorsDrawn => 'Como en el dibujo';

  @override
  String get pdfColorsGray => 'Escala de grises';

  @override
  String get pdfColorsBlack => 'Todo en negro';

  @override
  String get pdfFileType => 'Documento PDF';

  @override
  String get preparingPdf => 'Preparando el PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Estos caracteres no se pudieron incluir y aparecen como ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Imágenes omitidas: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'No se pudo imprimir: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Añadir dobladillo';

  @override
  String get sheetStartMiter => 'Inglete inicial';

  @override
  String get sheetEndMiter => 'Inglete final';

  @override
  String get sheetReliefWidth => 'Ancho del desahogo';

  @override
  String get sheetReliefDepth => 'Profundidad del desahogo';

  @override
  String get sheetMeasure => 'Longitud desde';

  @override
  String get sheetMeasureOutside => 'Caras exteriores';

  @override
  String get sheetMeasureTangent => 'Fin del pliegue';

  @override
  String get sheetMeasureInside => 'Caras interiores';

  @override
  String get sheetBendOffset => 'Desfase';

  @override
  String get sheetEdgeOptions => 'Opciones de la arista';

  @override
  String get sheetRadiusType => 'Tipo de radio';

  @override
  String get sheetRadiusInside => 'Interior';

  @override
  String get sheetRadiusOutside => 'Exterior';

  @override
  String get sheetAngleType => 'Tipo de ángulo';

  @override
  String get sheetAngleBend => 'Ángulo de plegado';

  @override
  String get sheetAngleIncluded => 'Ángulo comprendido';

  @override
  String get sheetBendTangent => 'Tangente al pliegue';

  @override
  String get sheetStartExtension => 'Extensión inicial';

  @override
  String get sheetEndExtension => 'Extensión final';

  @override
  String get sheetAsPart => 'Como la pieza';

  @override
  String get sheetAddEdge => 'Plegar otra arista';

  @override
  String sheetHole(int number) {
    return 'Agujero $number';
  }

  @override
  String get sheetRoundHole => 'Agujero redondo';

  @override
  String get sheetRectangularHole => 'Agujero rectangular';

  @override
  String get sheetWidth => 'Ancho';

  @override
  String get sheetStartCorner => 'Esquina inicial';

  @override
  String get sheetEndCorner => 'Esquina final';

  @override
  String get sheetCornerOpen => 'Abierta';

  @override
  String get sheetCornerMeet => 'Bordes unidos';

  @override
  String get sheetCornerCovers => 'Cubre la otra';

  @override
  String get sheetCornerCovered => 'Cubierta por la otra';

  @override
  String get sheetGap => 'Separación';

  @override
  String get sheetCloseCorners => 'Cerrar esquinas';

  @override
  String get propWidth => 'Anchura';

  @override
  String get propViewLocked => 'Vista bloqueada';

  @override
  String get propViewOn => 'Activada';

  @override
  String get propFrozenLayers => 'Capas inutilizadas';

  @override
  String statusHidden(int count) {
    return '$count ocultos';
  }

  @override
  String get solids => 'Sólidos';

  @override
  String get solidAdd => 'Añadir';

  @override
  String get solidBox => 'Caja';

  @override
  String get solidWedge => 'Cuña';

  @override
  String get solidCylinder => 'Cilindro';

  @override
  String get solidCone => 'Cono';

  @override
  String get solidSphere => 'Esfera';

  @override
  String get solidTorus => 'Toroide';

  @override
  String get solidExtrusion => 'Extrusión';

  @override
  String get solidRevolution => 'Revolución';

  @override
  String get solidExtrude => 'Extruir contorno';

  @override
  String get solidRevolve => 'Revolucionar contorno';

  @override
  String get solidOutlineHint =>
      'Para extruir o revolucionar, seleccione primero contornos cerrados en el dibujo. Una línea suelta seleccionada con ellos es el eje de giro.';

  @override
  String get solidTopRadius => 'Radio superior';

  @override
  String get solidTubeRadius => 'Radio del tubo';

  @override
  String get solidVolume => 'Volumen';

  @override
  String get solidDelete => 'Eliminar sólido';

  @override
  String get solidOpen => 'Abrir sólidos…';

  @override
  String get solidExportStep => 'Exportar STEP…';

  @override
  String get solidExportStl => 'Exportar STL…';

  @override
  String get solidNeedsOutline => 'Seleccione primero un contorno cerrado.';

  @override
  String get statusTrack => 'RASTREO';

  @override
  String get statusTrackTooltip => 'Rastreo de referencia a objetos (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Clic derecho para configurar';
  }

  @override
  String get viewportLeave => 'Volver a la hoja';

  @override
  String get textStyles => 'Estilos de texto';

  @override
  String get textStyle => 'Estilo de texto';

  @override
  String get textStyleEdit => 'Editar estilos de texto';

  @override
  String get propFont => 'Fuente';

  @override
  String get fontDefault => 'Fuente predeterminada';

  @override
  String get fontsOfComputer => 'Usar las fuentes de este equipo…';

  @override
  String get fontBold => 'Negrita';

  @override
  String get fontItalic => 'Cursiva';

  @override
  String get textFixedHeight => 'Altura fija (0: preguntar)';

  @override
  String get textWidthFactor => 'Factor de anchura';

  @override
  String get textSlant => 'Inclinación (°)';

  @override
  String get dimStyles => 'Estilos de cota';

  @override
  String get dimStyle => 'Estilo de cota';

  @override
  String get dimStyleAuto => 'Automático';

  @override
  String get dimStyleNew => 'Estilo nuevo';

  @override
  String get dimStyleTaken => 'Ya existe un estilo con ese nombre.';

  @override
  String get dimStyleEdit => 'Editar estilos de cota';

  @override
  String get dimTextHeight => 'Altura del texto';

  @override
  String get dimArrowSize => 'Tamaño de flecha';

  @override
  String get dimDecimals => 'Decimales';

  @override
  String get dimTrailingZeros => 'Mostrar ceros finales';

  @override
  String get dimScale => 'Escala general';

  @override
  String get dimFactor => 'Factor de medida';

  @override
  String get dimPrefix => 'Prefijo';

  @override
  String get dimSuffix => 'Sufijo';

  @override
  String get dimArrowheads => 'Puntas de flecha';

  @override
  String get dimArrow => 'Flecha';

  @override
  String get dimTick => 'Trazo oblicuo';

  @override
  String get dimTextPlace => 'Posición del texto';

  @override
  String get dimTextAbove => 'Sobre la línea';

  @override
  String get dimTextInLine => 'En la línea';

  @override
  String get dimTextBelow => 'Bajo la línea';

  @override
  String get dimTextTurn => 'Dirección del texto';

  @override
  String get dimTextAlong => 'A lo largo de la línea';

  @override
  String get dimTextLevel => 'Horizontal';

  @override
  String get dimLineGap => 'Separación del objeto';

  @override
  String get dimLinePast => 'Extensión tras la línea';

  @override
  String get sheetAddJog => 'Añadir escalón';

  @override
  String sheetJog(int number) {
    return 'Escalón $number';
  }

  @override
  String get sheetJogKeeps => 'La pieza conserva su tamaño';

  @override
  String get sheetJogAdds => 'Se añade a la pieza';

  @override
  String get sheetRoundStamp => 'Embutido redondo';

  @override
  String get sheetRectangularStamp => 'Embutido rectangular';

  @override
  String get sheetAddLouvre => 'Persiana';

  @override
  String sheetStamp(int number) {
    return 'Embutido $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Persiana $number';
  }

  @override
  String get sheetDepth => 'Profundidad';

  @override
  String get sheetCornerRadius => 'Radio de esquina';

  @override
  String get sheetOpenBottom => 'Fondo abierto';

  @override
  String get sheetMakeStamp => 'Convertir en embutido';

  @override
  String get sheetDeleteForm => 'Eliminar';

  @override
  String get sheetProblemFormNoRoom =>
      'Un embutido, una persiana o una nervadura está demasiado cerca de un borde, un pliegue, un agujero u otro elemento.';

  @override
  String get paperPortrait => 'Vertical';

  @override
  String get paperLandscape => 'Horizontal';

  @override
  String get solidUnion => 'Unión';

  @override
  String get solidSubtraction => 'Diferencia';

  @override
  String get solidIntersection => 'Intersección';

  @override
  String get solidPickOther => 'Haga clic en el sólido con el que combinarlo.';

  @override
  String get solidPickTool => 'Haga clic en el sólido que se va a restar.';

  @override
  String get solidSeparate => 'Separar';

  @override
  String get solidPickEdges => 'Primero haga clic en aristas en la vista.';

  @override
  String get solidRestoreEdges => 'Restaurar aristas';

  @override
  String get view3d => 'Vista 3D';

  @override
  String get backToPlan => 'Volver a la planta';

  @override
  String get viewFrom => 'Ver desde';

  @override
  String get viewSouthwest => 'Isométrico suroeste';

  @override
  String get viewSoutheast => 'Isométrico sureste';

  @override
  String get viewNortheast => 'Isométrico noreste';

  @override
  String get viewNorthwest => 'Isométrico noroeste';

  @override
  String get viewBottom => 'Inferior';

  @override
  String get viewBack => 'Posterior';

  @override
  String get viewLeft => 'Izquierda';

  @override
  String get styleWireframe => 'Estructura alámbrica';

  @override
  String get styleHidden => 'Líneas ocultas';

  @override
  String get styleShaded => 'Sombreado';

  @override
  String get styleShadedWithEdges => 'Sombreado con aristas';

  @override
  String get importPdf => 'Importar PDF…';

  @override
  String get importPdfAsDrawing => 'Importar como dibujo…';

  @override
  String get importPdfTitle => 'Importar PDF';

  @override
  String get importButton => 'Importar';

  @override
  String get importPdfPages => 'Páginas';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Esta página ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Las $countString páginas';
  }

  @override
  String get importPdfScale => 'Escala';

  @override
  String get importPdfScaleHelp =>
      'La escala impresa en el plano, para que las longitudes salgan a tamaño real.';

  @override
  String get importPdfScaleFound => 'Encontrada en el PDF.';

  @override
  String get importPdfInto => 'Importar en';

  @override
  String get importPdfInclude => 'Incluir';

  @override
  String get importPdfText => 'Texto';

  @override
  String get importPdfFills => 'Áreas rellenas';

  @override
  String get importPdfPictures => 'Imágenes';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objetos importados de $name',
      many: '$countString de objetos importados de $name',
      one: '$countString objeto importado de $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Es un escaneo o una imagen, así que sus líneas no se pueden editar una a una.';

  @override
  String importPdfLeftOut(String items) {
    return 'Omitido: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'No se encontró nada que importar en $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name está protegido con contraseña y no se puede abrir';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Estas imágenes del PDF no están en el archivo: $files';
  }

  @override
  String get sketch => 'Boceto';

  @override
  String get sketchEdit => 'Editar boceto';

  @override
  String get sketchFinish => 'Finalizar';

  @override
  String get sketchConflict =>
      'No es compatible con las demás restricciones y cotas.';

  @override
  String get sketchNeedless => 'El boceto ya lo cumple, así que no hace falta.';

  @override
  String get sketchHintSelect =>
      'Haga clic en líneas y puntos para restringirlos, o arrástrelos. Mayús añade a la selección.';

  @override
  String get sketchHintLine =>
      'Haga clic donde empieza y termina cada línea. Esc para terminar.';

  @override
  String get sketchHintRectangle => 'Haga clic en dos esquinas opuestas.';

  @override
  String get sketchHintCircle =>
      'Haga clic en el centro y luego en un punto del círculo.';

  @override
  String get sketchHintArc =>
      'Haga clic en los dos extremos del arco y luego en un punto de él.';

  @override
  String get sketchHintFillet =>
      'Haga clic en una esquina entre dos líneas para redondearla.';

  @override
  String get sketchHintDimension =>
      'Haga clic en una línea, un círculo o dos objetos, y luego donde va la cota.';

  @override
  String get sketchCoincident => 'Coincidente';

  @override
  String get sketchParallel => 'Paralela';

  @override
  String get sketchCollinear => 'Colineal';

  @override
  String get sketchEqual => 'Igual';

  @override
  String get sketchSymmetric => 'Simétrico';

  @override
  String get sketchConcentric => 'Concéntrico';

  @override
  String get sketchFixed => 'Fijo';

  @override
  String get sketchConstruction => 'Construcción';

  @override
  String get sketchConstraints => 'Restricciones';

  @override
  String get sketchPickFirst =>
      'Seleccione líneas, círculos o puntos para restringirlos.';

  @override
  String get sketchDimensions => 'Cotas';

  @override
  String get sketchDefined => 'Totalmente definido';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count tamaños o posiciones libres',
      one: 'Queda 1 tamaño o posición libre',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Ajustar al papel';

  @override
  String get pdfScaleHelp =>
      'Para el modelo. Las presentaciones conservan su propia escala.';

  @override
  String get pdfCutOff =>
      'A esta escala el dibujo es más grande que el papel, así que los bordes quedan cortados.';

  @override
  String get pdfArea => 'Parte del modelo';

  @override
  String get pdfAreaAll => 'Todo';

  @override
  String get pdfAreaView => 'Lo que muestra la ventana';

  @override
  String get workshopDrawing => 'Plano de taller';

  @override
  String get workshopDrawingMenu => 'Crear plano de taller…';

  @override
  String get workshopTitle => 'Título';

  @override
  String get workshopNumber => 'Número de plano';

  @override
  String get workshopRevision => 'Revisión';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Acabado';

  @override
  String get workshopDrawnBy => 'Dibujado por';

  @override
  String get workshopDate => 'Fecha';

  @override
  String get workshopHidden => 'Líneas ocultas';

  @override
  String get workshopTangent => 'Líneas donde empiezan los pliegues';

  @override
  String get workshopSection => 'Vista en sección';

  @override
  String workshopSectionName(String letters) {
    return 'Sección $letters';
  }

  @override
  String get workshopIsometric => 'Isométrica';

  @override
  String get workshopBend => 'Pliegue';

  @override
  String get workshopSheet => 'Hoja';

  @override
  String get sketchHintTrim =>
      'Haga clic en el tramo de una línea, un arco o un círculo que quiera recortar.';

  @override
  String get viewPerspective => 'Perspectiva';

  @override
  String get sketchHintNew =>
      'Dibuje un contorno cerrado para una placa, o la vista lateral abierta de una pieza para plegarla.';

  @override
  String get sheetProfile => 'Perfil';

  @override
  String get sheetEditProfile => 'Editar perfil';

  @override
  String get sheetProfileFlip => 'Chapa al otro lado de la línea';

  @override
  String get sheetProfileDrives =>
      'El perfil determina su longitud y su pliegue.';

  @override
  String get assembly => 'Ensamblaje';

  @override
  String assemblyPart(int number) {
    return 'Pieza $number';
  }

  @override
  String get assemblyNoParts => 'Este dibujo no tiene piezas 3D.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas',
      many: '$count piezas',
      one: '1 pieza',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Seleccionar';

  @override
  String get assemblyDrag => 'Arrastrar';

  @override
  String get assemblyFit => 'Encajar';

  @override
  String get assemblySelectHint =>
      'Haga clic en las piezas para seleccionarlas. Mantenga pulsada la tecla Mayús para añadir más.';

  @override
  String get assemblyDragHint =>
      'Arrastre una pieza para deslizarla por la cara por la que la toma.';

  @override
  String get assemblyFitFirst =>
      'Haga clic en una cara, un agujero o una arista de la pieza que se va a mover.';

  @override
  String assemblyFitSecond(String part) {
    return 'Haga clic en el lugar de otra pieza donde debe ir. Se moverá $part.';
  }

  @override
  String get assemblyRefused =>
      'No es posible junto con los encajes anteriores.';

  @override
  String get assemblyDistance => 'Distancia entre ambos';

  @override
  String get assemblyFlip => 'Invertir';

  @override
  String get assemblyNoneSelected => 'Ninguna pieza seleccionada';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas seleccionadas',
      many: '$count piezas seleccionadas',
      one: '1 pieza seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Mover';

  @override
  String get assemblyAngle => 'Ángulo';

  @override
  String assemblyTurn(String axis) {
    return 'Girar sobre $axis';
  }

  @override
  String get assemblyTurned => 'Girar';

  @override
  String get assemblyCopies => 'Copias en fila';

  @override
  String get assemblyCount => 'Número de copias';

  @override
  String get assemblySpacing => 'Separación';

  @override
  String get assemblyCopy => 'Copiar';

  @override
  String get assemblyCheck => 'Comprobar';

  @override
  String get assemblyClashes => 'Buscar interferencias';

  @override
  String get assemblyNoClash => 'Ninguna pieza se solapa.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pares de piezas se solapan',
      many: '$count pares de piezas se solapan',
      one: '1 par de piezas se solapa',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count piezas tienen huecos en su superficie, así que la comprobación no es segura para ellas.',
      many:
          '$count piezas tienen huecos en su superficie, así que la comprobación no es segura para ellas.',
      one: '1 pieza tiene huecos en su superficie, así que la comprobación no es segura para ella.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Al menos $depth de profundidad';
  }

  @override
  String get assemblyPartsList => 'Lista de piezas';

  @override
  String get assemblyItem => 'N.º';

  @override
  String get assemblyName => 'Nombre';

  @override
  String get assemblyQuantity => 'Cantidad';

  @override
  String get assemblySize => 'Medidas totales';

  @override
  String get assemblyCopyList => 'Copiar como texto';

  @override
  String get lasercutMenu => 'Crear archivo de corte láser…';

  @override
  String get lasercutFile => 'Archivo de corte láser';

  @override
  String get lasercutQuantity => 'Cantidad';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se omiten $countString sólidos: no están plegados a partir de una sola chapa.',
      one: 'Se omite 1 sólido: no está plegado a partir de una sola chapa.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Aquí no hay ninguna pieza de chapa que cortar. Seleccione una o vaya al dibujo que contiene la pieza 3D.';

  @override
  String get visualStyle => 'Estilo visual';

  @override
  String get styleRealistic => 'Realista';

  @override
  String get styleConceptual => 'Conceptual';

  @override
  String get styleShadesOfGray => 'Tonos de gris';

  @override
  String get styleXRay => 'Rayos X';

  @override
  String get styleSketchy => 'Boceto';

  @override
  String get styleNeedsViewport => 'Seleccione primero una ventana gráfica.';

  @override
  String get editPart => 'Editar pieza';

  @override
  String get turnOffLayer => 'Desactivar';

  @override
  String get sheetNewPart => 'Nueva pieza';

  @override
  String get sheetHistory => 'Historial';

  @override
  String get sheetExport => 'Exportar';

  @override
  String get sheetClickEdge => 'Haga clic en una arista de la pieza.';

  @override
  String get sheetRename => 'Cambiar nombre';

  @override
  String get sheetRollBack => 'Retroceder hasta aquí';

  @override
  String get sheetShowWhole => 'Mostrar la pieza completa';

  @override
  String get sheetLeaveOut => 'Desactivar';

  @override
  String get sheetPutBack => 'Reactivar';

  @override
  String get sheetFeatureMenu => 'Opciones';

  @override
  String get sheetOtherStep => 'No se puede cambiar aquí';

  @override
  String get snapNextPoint => 'Referencia para el siguiente punto';

  @override
  String get copyHistory => 'Copiar historial';

  @override
  String get solidFaceAdd => 'Añadir en la cara';

  @override
  String get solidFaceCut => 'Cortar desde la cara';

  @override
  String get solidPickFace =>
      'Haz clic en una cara plana para dibujar un croquis en ella.';

  @override
  String get solidFaceGone =>
      'La cara en la que se dibujó esto ya no existe, así que se queda donde estaba.';

  @override
  String get solidSketchHint => 'Dibuja uno o varios contornos cerrados.';

  @override
  String get closeTab => 'Cerrar pestaña';

  @override
  String get closeOtherTabs => 'Cerrar las demás';

  @override
  String get closeTabsToRight => 'Cerrar pestañas a la derecha';

  @override
  String get closeAllTabs => 'Cerrar todo';

  @override
  String get sortTabsByName => 'Ordenar pestañas por nombre';

  @override
  String get viewAllTabs => 'Ver todas las pestañas';

  @override
  String get openTabs => 'Pestañas abiertas';

  @override
  String get tabs => 'Pestañas';

  @override
  String get selectTabs => 'Seleccionar pestañas';

  @override
  String get searchTabs => 'Buscar pestañas';

  @override
  String get clearTabSearch => 'Borrar búsqueda';

  @override
  String get noMatchingTabs => 'No hay pestañas que coincidan';

  @override
  String get closeSelectedTabs => 'Cerrar seleccionadas';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString abiertas';
  }

  @override
  String get saveCopies => 'Guardar copias';

  @override
  String get saveChangesTitle => '¿Guardar los cambios?';

  @override
  String get dontSave => 'No guardar';

  @override
  String get saveAll => 'Guardar todo';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documentos tienen cambios sin guardar.',
      one: 'Un documento tiene cambios sin guardar.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Mostrar en la carpeta';

  @override
  String get couldNotShowInFolder =>
      'No se pudo mostrar el archivo en su carpeta.';

  @override
  String get sheetAddBend => 'Añadir pliegue';

  @override
  String sheetBend(int number) {
    return 'Pliegue $number';
  }

  @override
  String get sheetFromEdge => 'Distancia a la arista';

  @override
  String get partFinishTip => 'Poner la pieza en el dibujo y volver';

  @override
  String get partSaveFile => 'Guardar en un archivo de pieza…';

  @override
  String get dockLeft => 'Anclar a la izquierda';

  @override
  String get dockRight => 'Anclar a la derecha';

  @override
  String get dockTop => 'Anclar arriba';

  @override
  String get dockBottom => 'Anclar abajo';

  @override
  String get dockFloat => 'Hacer flotante';

  @override
  String get dockCollapse => 'Contraer';

  @override
  String get dockExpand => 'Expandir';

  @override
  String get dockReset => 'Restablecer disposición de paneles';

  @override
  String get panels => 'Paneles';

  @override
  String get commandLinePanel => 'Línea de comandos';

  @override
  String get solidThroughAll => 'A través de todo';

  @override
  String get assemblyFits => 'Encajes';

  @override
  String get assemblyRemoveFit => 'Quitar encaje';

  @override
  String get assemblyFixed => 'Fija en su sitio';

  @override
  String get photoTitle => 'Calcar una foto';

  @override
  String get photoSheet => 'Hoja de marcas';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint => 'Imprima la hoja de marcas a tamaño real.';

  @override
  String get photoStepLay =>
      'Coloque la pieza plana entre los cuadrados, con luz suave de todos lados. Las sombras duras desplazan los bordes.';

  @override
  String get photoStepTake =>
      'Tome la foto desde arriba, con todos los cuadrados a la vista.';

  @override
  String get photoRulerAcross => 'Regla, ancho';

  @override
  String get photoRulerDown => 'Regla, alto';

  @override
  String get photoRulerHelp =>
      'Las impresoras rara vez respetan el tamaño. Mida las dos líneas impresas e introduzca lo que marca la regla.';

  @override
  String get photoEdge => 'Oscuridad del borde';

  @override
  String get photoRound => 'Redondear medidas a';

  @override
  String get photoLeaveOut => 'Haga clic en un agujero para omitirlo.';

  @override
  String get photoMakePart => 'Crear pieza de chapa';

  @override
  String get photoPlace => 'Añadir al dibujo';

  @override
  String get photoUnreadable =>
      'Esta imagen no se puede abrir aquí. Pruebe con JPEG o PNG.';

  @override
  String get photoNoSheet =>
      'No se encontró la hoja de marcas. Al menos cuatro cuadrados deben verse nítidos y completos.';

  @override
  String get photoNotFlat =>
      'Los cuadrados no se alinean. Ponga la hoja plana y repita la foto.';

  @override
  String get photoNoPart =>
      'No se encontró ninguna pieza en la hoja. Pruebe a cambiar la oscuridad del borde.';

  @override
  String get photoCutOff =>
      'La pieza tapa los cuadrados. Use una hoja mayor o centre la pieza.';

  @override
  String sheetCut(int number) {
    return 'Corte $number';
  }

  @override
  String get scanOpen => 'Abrir';

  @override
  String get scanUnits => 'Unidades del archivo';

  @override
  String get scanUp => 'Arriba';

  @override
  String scanSize(String size) {
    return 'Tamaño: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString puntos',
      one: '1 punto',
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
      other: '$countString triángulos',
      one: '1 triángulo',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Hay demasiados puntos, así que se muestra 1 de cada $countString.';
  }

  @override
  String get scanCompressed =>
      'No se pueden abrir escaneos LAZ comprimidos. Expórtalo como LAS.';

  @override
  String get scanEmpty => 'No contiene ningún punto.';

  @override
  String get scanUnreadable =>
      'Está dañado o no es un tipo de escaneo que DartCAD conozca.';

  @override
  String scanKeepBeside(String files) {
    return 'Guarda este escaneo en la misma carpeta que el dibujo: $files';
  }

  @override
  String get ribbonHome => 'Inicio';

  @override
  String get ribbonInsert => 'Insertar';

  @override
  String get ribbonAnnotate => 'Anotar';

  @override
  String get ribbonView => 'Vista';

  @override
  String get ribbonOutput => 'Salida';

  @override
  String get ribbonLayout => 'Presentación';

  @override
  String get ribbonBlock => 'Editor de bloques';

  @override
  String get ribbonCollapse => 'Contraer la cinta';

  @override
  String get ribbonExpand => 'Expandir la cinta';

  @override
  String get ribbonSelection => 'Selección';

  @override
  String get ribbonUtilities => 'Utilidades';

  @override
  String get ribbonClipboard => 'Portapapeles';

  @override
  String get ribbonMarkup => 'Marcas';

  @override
  String get ribbonCombine => 'Combinar';

  @override
  String get ribbonEdges => 'Aristas';

  @override
  String get ribbonNavigate => 'Navegar';

  @override
  String get ribbonViews2d => 'Vistas 2D';

  @override
  String get ribbonViewports => 'Ventanas gráficas';

  @override
  String get toolPolarArray => 'Matriz polar';

  @override
  String get toolDimLinear => 'Lineal';

  @override
  String get toolDimAligned => 'Alineada';

  @override
  String get toolDimOrdinate => 'Coordenada';

  @override
  String get toolDimContinue => 'Continua';

  @override
  String get toolDimBaseline => 'Línea base';

  @override
  String get toolLayerIsolate => 'Aislar capas';

  @override
  String get toolLayerRestore => 'Restaurar capas';

  @override
  String get toolLayerOff => 'Desactivar capas';

  @override
  String get toolCopyClip => 'Copiar al portapapeles';

  @override
  String get toolList => 'Lista';

  @override
  String get toolCoordinates => 'Coordenadas';

  @override
  String get toolCalculator => 'Calculadora';

  @override
  String get toolFind => 'Buscar';

  @override
  String get toolNewLayout => 'Nueva presentación';

  @override
  String get toolModelSpace => 'Modelo en la ventana';

  @override
  String get toolFilletEdge => 'Empalmar arista';

  @override
  String get toolChamferEdge => 'Achaflanar arista';

  @override
  String get ribbonBends => 'Pliegues';

  @override
  String get ribbonCutouts => 'Agujeros y embutidos';

  @override
  String get ribbonCustomize => 'Personalizar la cinta';

  @override
  String get ribbonCustomizeHint =>
      'Arrastre las herramientas y secciones a donde quiera, o haga doble clic en una herramienta para añadirla.';

  @override
  String get ribbonFindTool => 'Buscar una herramienta';

  @override
  String get ribbonAdd => 'Añadir a la cinta';

  @override
  String get ribbonRemove => 'Quitar de la cinta';

  @override
  String get ribbonLarge => 'Botón grande';

  @override
  String get ribbonMoveUp => 'Subir';

  @override
  String get ribbonMoveDown => 'Bajar';

  @override
  String get ribbonNewTab => 'Ficha nueva';

  @override
  String get ribbonNewGroup => 'Sección nueva';

  @override
  String get ribbonShowTab => 'Mostrar esta ficha';

  @override
  String get ribbonHideTab => 'Ocultar esta ficha';

  @override
  String get ribbonReset => 'Restablecer la estándar';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get sheetAddBead => 'Nervadura';

  @override
  String sheetBead(int number) {
    return 'Nervadura $number';
  }

  @override
  String get sheetSection => 'Sección transversal';

  @override
  String get sheetSectionRound => 'Redonda';

  @override
  String get sheetSectionFlat => 'Fondo plano';

  @override
  String get sheetSectionV => 'En V';

  @override
  String get moveToNewWindow => 'Mover a una ventana nueva';

  @override
  String get newWindow => 'Nueva ventana';

  @override
  String get newView => 'Nueva vista de este dibujo';

  @override
  String partEditing(String name) {
    return 'Editando $name';
  }

  @override
  String get paperTitle => 'Calcar un dibujo';

  @override
  String get paperStepTake =>
      'Abra un escaneo, o una foto tomada desde arriba con las cuatro esquinas del papel.';

  @override
  String get paperStepSize =>
      'Elija el tamaño del papel o introduzca la longitud real de una línea.';

  @override
  String get paperOther => 'Otro';

  @override
  String get paperCorners => 'Mover esquinas';

  @override
  String get paperUseCorners => 'Usar estas esquinas';

  @override
  String get paperCornersHelp =>
      'Arrastre cada control cerca de una esquina del papel. Luego se ajusta al borde.';

  @override
  String get paperSmooth => 'Suavizar líneas temblorosas';

  @override
  String get paperLetters => 'Conservar letras';

  @override
  String get paperLength => 'Longitud';

  @override
  String get paperDiameter => 'Diámetro';

  @override
  String get paperRadius => 'Radio';

  @override
  String get paperSizeHelp =>
      'Haga clic en una línea e introduzca su longitud real para fijar la escala.';

  @override
  String get paperNoLines =>
      'No se encontraron líneas. Pruebe a cambiar la oscuridad del borde.';

  @override
  String get sheetAddStiffener => 'Refuerzo';

  @override
  String sheetStiffener(int number) {
    return 'Refuerzo $number';
  }

  @override
  String get sheetAlongBend => 'Distancia a lo largo del pliegue';

  @override
  String get sheetStiffenerLength => 'Longitud de cada lado';

  @override
  String get ribbonModify3d => 'Modificar en 3D';

  @override
  String get ribbonRotateAxis => 'Girar sobre una recta';

  @override
  String get namedSizes => 'Medidas con nombre';

  @override
  String get namedSizesHint =>
      'Una medida puede ser un número, un nombre o una fórmula, como width / 2 - 1.5. Cámbiela aquí y todo lo que la usa cambia con ella.';

  @override
  String get namedSizesFormula => 'Medida o fórmula';

  @override
  String get namedSizesValue => 'Valor';

  @override
  String get sheetBendRule => 'Desplegar según';

  @override
  String get sheetOtherBends => 'Otros pliegues';

  @override
  String sheetEditBendTable(int count) {
    return 'Editar tabla de pliegues ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Pliegues que no están en la tabla: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Pliegues medidos para cada espesor, radio interior y ángulo. Los radios y ángulos intermedios se calculan.';

  @override
  String get importCsv => 'Importar CSV…';

  @override
  String get exportCsv => 'Exportar CSV…';

  @override
  String get sheetBendTableColumns =>
      'La primera línea debe nombrar las columnas: Thickness, Radius, Angle y K-factor, Allowance o Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'La línea $line no es un pliegue.';
  }

  @override
  String get history3d => 'Piezas e historial';

  @override
  String get historyFilterHint => 'Filtrar piezas y pasos';

  @override
  String get historyNone => 'Este dibujo no tiene piezas 3D.';

  @override
  String get historyNoMatch => 'Ninguna pieza ni paso coincide.';

  @override
  String get historyEditPart => 'Editar pieza';

  @override
  String get historyHide => 'Ocultar';

  @override
  String get historyShow => 'Mostrar';

  @override
  String get scanAdd => 'Añadir un escaneo 3D';

  @override
  String get scanFileType => 'Escaneos 3D';

  @override
  String get ribbonScans => 'Escaneos 3D';

  @override
  String get agents => 'Agentes de IA (MCP)';

  @override
  String get agentsAllow =>
      'Permitir que los agentes de este equipo usen DartCAD';

  @override
  String get agentsAbout =>
      'Solo pueden conectarse los programas de este equipo que tengan la clave. DartCAD le pregunta antes de que un agente reemplace un archivo.';

  @override
  String get agentsConnect =>
      'Para conectar Claude Code, ejecute esto una vez en un terminal:';

  @override
  String get agentsCopy => 'Copiar comando';

  @override
  String get agentsNewKey => 'Nueva clave';

  @override
  String agentsFailed(String error) {
    return 'Los agentes no pueden conectarse: $error';
  }

  @override
  String get agentsReplaceTitle =>
      '¿Permitir que el agente reemplace este archivo?';

  @override
  String agentsReplaceBody(String path) {
    return 'Un agente quiere sobrescribir $path. Se perdería el contenido actual del archivo.';
  }

  @override
  String get viewportOtherView => 'Otra vista';

  @override
  String get viewportCurrentView => 'Vista 3D actual';

  @override
  String get viewportsFilter => 'Buscar una ventana gráfica';

  @override
  String get viewportsNone =>
      'Esta presentación aún no tiene ventanas gráficas.';

  @override
  String get viewportsNoMatch => 'Ninguna ventana gráfica coincide.';

  @override
  String get viewportsOnLayout =>
      'Abra una presentación para ver sus ventanas gráficas.';

  @override
  String get viewportShowAll => 'Mostrar todo el modelo';

  @override
  String get viewportWorkInside => 'Trabajar dentro';

  @override
  String get solidSlant => 'Inclinación';

  @override
  String get solidSlantDirection => 'Dirección de inclinación';

  @override
  String get solidSmooth => 'Lados suaves';

  @override
  String get solidSquareStart => 'Perpendicular abajo';

  @override
  String get solidSquareEnd => 'Perpendicular arriba';

  @override
  String get stepAdd => 'Añadir un archivo STEP/IGES/SAT';

  @override
  String get stepFileType => 'Archivos STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Ya existe un bloque con ese nombre.';

  @override
  String get blocksFilter => 'Buscar un bloque';

  @override
  String get blocksNoMatch => 'Ningún bloque coincide.';

  @override
  String get blockOptions => 'Opciones del bloque';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Colocado $count veces en el dibujo',
      one: 'Colocado una vez en el dibujo',
      zero: 'No se usa en el dibujo',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Giro por pliegue en arcos (°)';

  @override
  String get sheetShellSeam => 'La unión mira a (°)';

  @override
  String get sheetShellOutside => 'Los contornos son el lado exterior';

  @override
  String get linksTitle => 'Referencias externas';

  @override
  String get linksReload => 'Recargar todo';

  @override
  String get linkOpen => 'Abrir archivo';

  @override
  String get linkFind => 'Buscar archivo…';

  @override
  String get linkBind => 'Incorporar a este dibujo';

  @override
  String get linkChanged => 'El archivo ha cambiado';

  @override
  String get linkMissing => 'Archivo no encontrado';

  @override
  String get linkOutside =>
      'En una carpeta no abierta antes: use Buscar archivo';

  @override
  String get linkUnreadable => 'No se puede leer el archivo';

  @override
  String linksChanged(String names) {
    return 'Archivos modificados: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Recargado: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Archivos referenciados no cargados: $names';
  }

  @override
  String get linksShow => 'Mostrar';

  @override
  String get linkSelf => 'Un dibujo no puede mostrarse a sí mismo.';

  @override
  String get chamferBy => 'Tamaño por';

  @override
  String get chamferEqual => 'Distancias iguales';

  @override
  String get chamferTwo => 'Dos distancias';

  @override
  String get chamferAngle => 'Distancia y ángulo';

  @override
  String get chamferSwap => 'Intercambiar lados';

  @override
  String get chamferSecond => 'Segunda distancia';

  @override
  String get toolThread => 'Rosca';

  @override
  String get threadSize => 'Tamaño de rosca';

  @override
  String get threadPitch => 'Paso';

  @override
  String get threadWhole => 'Toda la longitud';

  @override
  String get threadRemove => 'Quitar rosca';

  @override
  String get devTools => 'Herramientas para desarrolladores';

  @override
  String sheetBody(int number) {
    return 'Sólido unido $number';
  }

  @override
  String get threadNone => 'Ninguna';

  @override
  String get solidPulled => 'Cara extraída';

  @override
  String get solidPushed => 'Cara empujada';

  @override
  String get cutViewOff => 'Dejar de cortar';

  @override
  String get shellRemove => 'Volver a rellenar';

  @override
  String get propDensity => 'Densidad (g/cm³)';

  @override
  String get propWeight => 'Peso (kg)';

  @override
  String get crashTitle => 'DartCAD falló la última vez';

  @override
  String get crashQuestion =>
      '¿Quieres enviar este informe para ayudar a solucionar el problema? Esto es todo lo que se enviará.';

  @override
  String get crashSend => 'Enviar';

  @override
  String get crashDecline => 'No enviar';

  @override
  String get crashSent => 'Informe de fallo enviado';

  @override
  String get crashFailure =>
      'No se pudo enviar el informe. Comprueba tu conexión y vuelve a intentarlo.';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get crashWebTitle => 'Se produjo un error en DartCAD la última vez';

  @override
  String get saveAsDwg => 'Guardar como DWG…';

  @override
  String get dwgCheckFile =>
      'Guardar como DWG es una función nueva. Compruebe la copia en el programa CAD de destino antes de usarla.';

  @override
  String get dwgInUse => 'Este archivo está abierto';

  @override
  String get dwgChooseAnother => 'Elegir otro nombre';

  @override
  String get dwgTransparency => 'Objetos y capas que pierden transparencia';

  @override
  String get dwgClip => 'Límites de recorte';

  @override
  String get dwgLinks => 'Vínculos entre objetos';

  @override
  String get dwgPartEdits =>
      'La copia no incluirá todos los cambios de la pieza.';

  @override
  String get dwgOtherData =>
      'Datos guardados por otros programas que DartCAD no muestra';

  @override
  String get dwgCopyTitle => '¿Guardar una copia en DWG?';

  @override
  String get dwgNearestColor =>
      'Colores que cambian al más cercano de los 255 estándar';

  @override
  String get dwgRenamed => 'Elementos renombrados';

  @override
  String get dwgViewportLayers => 'Ajustes de capa de la ventana gráfica';

  @override
  String get dwgSolidEdges =>
      'Sólidos 3D de los que solo se guardan las aristas';

  @override
  String get dwgSolidFaces => 'Caras de sólidos 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'No se pudieron comprobar estas rutas de referencia en la copia\n$names';
  }
}
