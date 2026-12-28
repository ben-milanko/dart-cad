// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class DartCadViewerLocalizationsEs extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get create => 'Crear';

  @override
  String get clear => 'Borrar';

  @override
  String get layersTitle => 'Capas';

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
  String get newLayer => 'Nueva capa';

  @override
  String get layersShowAll => 'Todas';

  @override
  String get layersShowNone => 'Ninguna';

  @override
  String get layersFilterHint => 'Filtrar capas';

  @override
  String get noLayers => 'No hay capas';

  @override
  String get noLayersMatch => 'Ninguna capa coincide';

  @override
  String get layerNameLabel => 'Nombre';

  @override
  String get layerNameEmpty => 'Introduzca un nombre';

  @override
  String get layerNameTaken => 'Ya existe una capa con ese nombre';

  @override
  String get currentLayerTooltip =>
      'Capa actual: los objetos nuevos se crean aquí';

  @override
  String get lockedLayerTooltip => 'Bloqueada: no se puede designar';

  @override
  String get showOnlyThisLayer => 'Mostrar solo esta capa';

  @override
  String get makeLayerCurrent => 'Establecer como actual';

  @override
  String get lockLayer => 'Bloquear';

  @override
  String get unlockLayer => 'Desbloquear';

  @override
  String get layerColor => 'Color';

  @override
  String get layerOptions => 'Opciones de capa';

  @override
  String get undoLayerColor => 'Color de capa';

  @override
  String get undoLockLayer => 'Bloquear capa';

  @override
  String get undoUnlockLayer => 'Desbloquear capa';

  @override
  String get freezeLayer => 'Inutilizar';

  @override
  String get thawLayer => 'Reutilizar';

  @override
  String get renameLayer => 'Cambiar nombre';

  @override
  String get deleteLayer => 'Suprimir';

  @override
  String get deleteLayerBlocked =>
      'No se pueden suprimir la capa 0, la capa actual ni las capas en uso';

  @override
  String get frozenLayerTooltip =>
      'Inutilizada: oculta, junto con los bloques situados en ella';

  @override
  String get undoFreezeLayer => 'Inutilizar capa';

  @override
  String get undoThawLayer => 'Reutilizar capa';

  @override
  String get undoRenameLayer => 'Cambiar nombre de capa';

  @override
  String get undoDeleteLayer => 'Suprimir capa';

  @override
  String get undoLayerVisibility => 'Visibilidad de capas';

  @override
  String get colorByLayer => 'PorCapa';

  @override
  String get colorByBlock => 'PorBloque';

  @override
  String get colorRed => 'Rojo';

  @override
  String get colorYellow => 'Amarillo';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorCyan => 'Cian';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Blanco';

  @override
  String get colorGray => 'Gris';

  @override
  String get colorLightGray => 'Gris claro';

  @override
  String get linetypeContinuous => 'Continua';

  @override
  String get lineweightDefault => 'Por defecto';

  @override
  String get modelSpace => 'Modelo';

  @override
  String blockSpace(String name) {
    return 'Bloque: $name';
  }

  @override
  String get formatUnknown => 'Desconocido';

  @override
  String get osnapEndpoint => 'Punto final';

  @override
  String get osnapMidpoint => 'Punto medio';

  @override
  String get osnapCenter => 'Centro';

  @override
  String get osnapQuadrant => 'Cuadrante';

  @override
  String get osnapNode => 'Punto';

  @override
  String get osnapInsertion => 'Inserción';

  @override
  String get osnapIntersection => 'Intersección';

  @override
  String get osnapPerpendicular => 'Perpendicular';

  @override
  String get osnapNearest => 'Cercano';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Línea';

  @override
  String get entityPoint => 'Punto';

  @override
  String get entityCircle => 'Círculo';

  @override
  String get entityArc => 'Arco';

  @override
  String get entityEllipse => 'Elipse';

  @override
  String get entityPolyline => 'Polilínea';

  @override
  String get entity3dPolyline => 'Polilínea 3D';

  @override
  String get entitySolid => 'Sólido';

  @override
  String get entity3dFace => 'Cara 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Texto';

  @override
  String get entityMText => 'Texto de líneas múltiples';

  @override
  String get entityDimension => 'Cota';

  @override
  String get entityBlockReference => 'Referencia a bloque';

  @override
  String get entityViewport => 'Ventana gráfica';

  @override
  String get entityHatch => 'Sombreado';

  @override
  String get entityLeader => 'Directriz';

  @override
  String get entityImage => 'Imagen';

  @override
  String get entityWipeout => 'Cobertura';

  @override
  String get entityMultiline => 'Línea múltiple';

  @override
  String get entityConstructionLine => 'Línea auxiliar';

  @override
  String get entityRay => 'Rayo';

  @override
  String get entityTolerance => 'Tolerancia';

  @override
  String get entityAttributeDefinition => 'Definición de atributo';

  @override
  String get commandLine => 'Línea';

  @override
  String get commandPolyline => 'Polilínea';

  @override
  String get commandCircle => 'Círculo';

  @override
  String get commandArc => 'Arco';

  @override
  String get commandRectangle => 'Rectángulo';

  @override
  String get commandText => 'Texto';

  @override
  String get commandAttribute => 'Atributo';

  @override
  String get commandBlock => 'Bloque';

  @override
  String get commandInsert => 'Insertar bloque';

  @override
  String get commandEditBlock => 'Editar bloque';

  @override
  String get commandUpdateAttributes => 'Actualizar atributos';

  @override
  String get commandPoint => 'Punto';

  @override
  String get commandPolygon => 'Polígono';

  @override
  String get commandDimension => 'Cota';

  @override
  String get commandHatch => 'Sombreado';

  @override
  String get commandMove => 'Desplazar';

  @override
  String get commandCut => 'Cortar';

  @override
  String get commandCopyBase => 'Copiar con punto base';

  @override
  String get commandPaste => 'Pegar';

  @override
  String get commandPasteOriginal => 'Pegar en coordenadas originales';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'No se ha copiado nada';

  @override
  String get helpCopyclip => 'Copia objetos al portapapeles';

  @override
  String get helpCutclip => 'Mueve objetos al portapapeles';

  @override
  String get helpCopybase => 'Copia objetos al portapapeles con un punto base';

  @override
  String get helpPasteclip => 'Pega lo copiado en el puntero';

  @override
  String get helpPasteorig => 'Pega lo copiado donde estaba';

  @override
  String get commandCopy => 'Copiar';

  @override
  String get commandRotate => 'Girar';

  @override
  String get commandScale => 'Escala';

  @override
  String get commandMirror => 'Simetría';

  @override
  String get commandOffset => 'Desfase';

  @override
  String get commandStretch => 'Estirar';

  @override
  String get commandTrim => 'Recortar';

  @override
  String get commandExtend => 'Alargar';

  @override
  String get commandFillet => 'Empalme';

  @override
  String get commandChamfer => 'Chaflán';

  @override
  String get commandBreak => 'Parte';

  @override
  String get commandArray => 'Matriz';

  @override
  String get commandJoin => 'Juntar';

  @override
  String get commandExplode => 'Descomponer';

  @override
  String get commandMatchProperties => 'Igualar propiedades';

  @override
  String get commandErase => 'Borrar';

  @override
  String get helpLine => 'Dibuja segmentos de línea';

  @override
  String get helpPline => 'Dibuja una polilínea';

  @override
  String get helpCircle => 'Círculo por centro y radio';

  @override
  String get helpArc => 'Arco por tres puntos';

  @override
  String get helpRectang => 'Rectángulo por dos esquinas';

  @override
  String get helpEllipse => 'Elipse por sus ejes';

  @override
  String get helpPolygon => 'Polígono regular por centro o lado';

  @override
  String get helpText => 'Texto de una línea';

  @override
  String get helpMtext => 'Texto de varias líneas ajustado a un recuadro';

  @override
  String get helpPoint => 'Punto';

  @override
  String get helpAttdef =>
      'Texto con un valor propio en cada referencia de un bloque';

  @override
  String get helpBlock =>
      'Crear un bloque con objetos para insertarlo cuantas veces se quiera';

  @override
  String get helpInsert => 'Insertar un bloque';

  @override
  String get helpBedit =>
      'Cambiar un bloque en todos los lugares donde aparece';

  @override
  String get helpBclose => 'Salir del bloque que se está editando';

  @override
  String get helpAttsync =>
      'Dar a los bloques colocados los atributos que su bloque tiene ahora';

  @override
  String get helpDimlinear => 'Cota horizontal o vertical';

  @override
  String get helpDimaligned => 'Cota alineada con dos puntos';

  @override
  String get helpHatch => 'Rellenar un área u objetos cerrados';

  @override
  String get helpStretch =>
      'Estira los puntos dentro de una ventana de captura';

  @override
  String get helpMatchprop => 'Copia las propiedades de un objeto a otros';

  @override
  String get helpJoin => 'Junta líneas, arcos y polilíneas conectados';

  @override
  String get helpMove => 'Desplaza objetos';

  @override
  String get helpCopy => 'Copia objetos';

  @override
  String get helpRotate => 'Gira objetos';

  @override
  String get helpScale => 'Cambia la escala de objetos';

  @override
  String get helpMirror => 'Crea una copia simétrica de objetos';

  @override
  String get helpOffset => 'Desfasa líneas, círculos, arcos y polilíneas';

  @override
  String get helpTrim => 'Recorta objetos en sus intersecciones';

  @override
  String get helpExtend =>
      'Alarga líneas, arcos y polilíneas hasta el contorno más cercano';

  @override
  String get helpFillet =>
      'Redondea o cierra en ángulo vivo la esquina entre líneas, arcos, círculos o segmentos de polilínea';

  @override
  String get helpChamfer => 'Bisela la esquina entre dos líneas';

  @override
  String get helpBreak => 'Elimina parte de un objeto o lo divide';

  @override
  String get helpExplode => 'Descompone bloques y polilíneas en sus partes';

  @override
  String get helpArray => 'Copia objetos en filas y columnas';

  @override
  String get helpArraypolar => 'Copia objetos alrededor de un centro';

  @override
  String get helpErase => 'Borra objetos';

  @override
  String get helpUndo => 'Deshace el último cambio';

  @override
  String get helpRedo => 'Rehace';

  @override
  String get helpZoom => 'Zoom extensión o ventana';

  @override
  String get helpDist => 'Mide una distancia';

  @override
  String get promptFirstPoint => 'Precise primer punto';

  @override
  String get promptNextPoint => 'Precise punto siguiente';

  @override
  String get promptStartPoint => 'Precise punto inicial';

  @override
  String get promptCenterPoint => 'Precise punto central';

  @override
  String get promptRadius =>
      'Precise radio (escriba un valor o designe un punto)';

  @override
  String get promptArcStart => 'Precise punto inicial del arco';

  @override
  String get promptArcSecond => 'Precise segundo punto del arco';

  @override
  String get promptArcEnd => 'Precise punto final del arco';

  @override
  String get promptFirstCorner => 'Precise primera esquina';

  @override
  String get promptOtherCorner => 'Precise esquina opuesta (o @anchura,altura)';

  @override
  String get promptEllipseAxisStart => 'Precise punto final del eje';

  @override
  String get promptEllipseAxisEnd => 'Precise el otro punto final del eje';

  @override
  String get promptEllipseCenter => 'Precise centro de la elipse';

  @override
  String get promptEllipseOther => 'Precise distancia al otro eje';

  @override
  String promptPolygonSides(String count) {
    return 'Indique número de lados <$count>';
  }

  @override
  String get promptPolygonCenter => 'Precise centro del polígono';

  @override
  String get promptPolygonFit =>
      '¿Inscrito en el círculo o circunscrito a él? <Inscrito>';

  @override
  String get promptPolygonEdgeStart => 'Precise primer punto final del lado';

  @override
  String get promptPolygonEdgeEnd => 'Precise segundo punto final del lado';

  @override
  String get promptPoint => 'Precise un punto';

  @override
  String get promptTextStart => 'Precise punto inicial del texto';

  @override
  String promptTextHeight(String height) {
    return 'Precise altura <$height>';
  }

  @override
  String get promptTextRotation => 'Precise ángulo de rotación del texto <0>';

  @override
  String promptTextStyle(String name) {
    return 'Escriba el nombre del estilo de texto <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'No hay ningún estilo de texto llamado $name';
  }

  @override
  String get promptEnterText => 'Escriba el texto';

  @override
  String get promptAttributeTag =>
      'Indique la etiqueta del atributo (su nombre, sin espacios)';

  @override
  String get promptAttributeQuestion =>
      'Indique la pregunta que se hará al insertar el bloque, o pulse Enter para ninguna';

  @override
  String get promptAttributeDefault =>
      'Indique el valor por defecto, o pulse Enter para ninguno';

  @override
  String get promptBlockName => 'Indique un nombre para el bloque';

  @override
  String promptRedefineBlock(String name) {
    return 'El bloque \"$name\" ya existe. ¿Reemplazarlo en todas partes? <No>';
  }

  @override
  String get promptInsertName =>
      'Indique el nombre del bloque que desea insertar';

  @override
  String get promptEditBlock => 'Indique el nombre del bloque que desea editar';

  @override
  String get promptSyncBlock =>
      'Indique el nombre del bloque cuyas referencias desea actualizar';

  @override
  String get promptInsertionPoint => 'Precise punto de inserción';

  @override
  String get promptMtextCorner =>
      'Precise esquina opuesta (o escriba una anchura)';

  @override
  String get promptMtextNext =>
      'Escriba la línea siguiente (Enter para terminar)';

  @override
  String get promptSelectObjects => 'Designe objetos';

  @override
  String get promptBasePoint => 'Precise punto base';

  @override
  String get promptSecondPoint => 'Precise segundo punto';

  @override
  String get promptSecondPointOrEnter =>
      'Precise segundo punto (Enter para terminar)';

  @override
  String get promptRotationAngle => 'Precise ángulo de rotación';

  @override
  String get promptScaleFactor => 'Precise factor de escala';

  @override
  String get promptMirrorFirst =>
      'Precise primer punto de la línea de simetría';

  @override
  String get promptMirrorSecond =>
      'Precise segundo punto de la línea de simetría';

  @override
  String get promptEraseSource => '¿Borrar objetos de origen? <No>';

  @override
  String get promptOffsetDistance => 'Precise distancia de desfase';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Precise distancia de desfase <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Designe objeto que desea desfasar (Enter para terminar)';

  @override
  String get promptOffsetSide => 'Precise punto en el lado de desfase';

  @override
  String get promptTrimSelect =>
      'Designe objeto que desea recortar (Enter para terminar)';

  @override
  String get promptExtendSelect =>
      'Designe objeto que desea alargar (Enter para terminar)';

  @override
  String promptFilletRadius(String radius) {
    return 'Precise radio de empalme <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Designe primer objeto (radio $radius)';
  }

  @override
  String get promptFilletSecond => 'Designe segundo objeto';

  @override
  String get promptChamferSecond => 'Designe segunda línea';

  @override
  String promptChamferDistance1(String distance) {
    return 'Precise primera distancia de chaflán <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Precise segunda distancia de chaflán <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Designe primera línea (distancias $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Designe objeto que desea partir';

  @override
  String get promptBreakFirst => 'Precise primer punto de ruptura';

  @override
  String get promptBreakSecond =>
      'Precise segundo punto de ruptura (@ divide sin hueco)';

  @override
  String get promptArrayRows => 'Indique número de filas <1>';

  @override
  String get promptArrayColumns => 'Indique número de columnas <4>';

  @override
  String get promptArrayRowGap => 'Precise la distancia entre filas';

  @override
  String get promptArrayColumnGap => 'Precise la distancia entre columnas';

  @override
  String get promptPolarCenter => 'Precise punto central de la matriz';

  @override
  String get promptPolarCount => 'Indique número de elementos <6>';

  @override
  String get promptPolarAngle => 'Precise el ángulo que rellenar <360>';

  @override
  String get promptDimFirst =>
      'Precise origen de la primera línea de referencia';

  @override
  String get promptDimSecond =>
      'Precise origen de la segunda línea de referencia';

  @override
  String get promptDimLocation => 'Precise ubicación de la línea de cota';

  @override
  String promptHatchPick(String pattern) {
    return 'Haga clic dentro de un área para sombrearla ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Designe contornos cerrados, Enter para sombrear ($pattern)';
  }

  @override
  String get promptStretchFirst =>
      'Precise primera esquina de la ventana de captura';

  @override
  String get promptStretchOpposite => 'Precise esquina opuesta';

  @override
  String get promptMatchSource => 'Designe objeto de origen';

  @override
  String get promptMatchDestination =>
      'Designe objeto(s) de destino (Enter para terminar)';

  @override
  String get keywordClose => 'Cerrar';

  @override
  String get keywordUndo => 'Deshacer';

  @override
  String get keywordYes => 'Sí';

  @override
  String get keywordNo => 'No';

  @override
  String get keywordRadius => 'Radio';

  @override
  String get keywordCenter => 'Centro';

  @override
  String get keywordEdge => 'Lado';

  @override
  String get keywordInscribed => 'Inscrito';

  @override
  String get keywordCircumscribed => 'Circunscrito';

  @override
  String get keywordHeight => 'Altura';

  @override
  String get keywordDistance => 'Distancia';

  @override
  String get keywordFirst => 'Primer punto';

  @override
  String get keywordSolid => 'Sólido';

  @override
  String get keywordLines => 'Líneas';

  @override
  String get keywordCross => 'Cruzado';

  @override
  String get noteOffsetNothing => 'A esa distancia no queda nada del objeto.';

  @override
  String get noteNoBoundary => 'No hay contorno en esa dirección.';

  @override
  String get noteNoCuttingEdge => 'El objeto no cruza ninguna arista de corte.';

  @override
  String get noteFilletUnsupported =>
      'FILLET funciona con líneas, arcos, círculos y polilíneas 2D.';

  @override
  String get noteFilletFailed => 'Ahí no cabe un empalme con ese radio.';

  @override
  String get noteChamferFailed =>
      'Las líneas son paralelas o demasiado cortas para esas distancias.';

  @override
  String get noteBreakUnsupported =>
      'BREAK funciona con líneas, arcos, círculos, elipses y polilíneas.';

  @override
  String get noteBreakFailed => 'No hay nada que partir entre esos puntos.';

  @override
  String get noteNothingExplodes =>
      'No hay nada en la selección que se pueda descomponer.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron descomponer $countString objetos.',
      one: 'No se pudo descomponer 1 objeto.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Los objetos seleccionados no encierran un área cerrada.';

  @override
  String get noteHatchNoArea =>
      'No hay un área cerrada alrededor de ese punto.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El contorno tiene $countString huecos, el mayor de $size en $point.',
      one: 'El contorno tiene un hueco de $size en $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'No hay nada en la selección conectado por los extremos.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objetos unidos en una polilínea.',
      one: '1 objeto unido en una polilínea.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Ese nombre no sirve para un bloque.';

  @override
  String noteBlockInItself(String name) {
    return 'El bloque \"$name\" no puede contenerse a sí mismo.';
  }

  @override
  String get noteNoBlocks =>
      'Este dibujo no tiene bloques. Cree uno con BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'No existe el bloque \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString referencias de bloque actualizadas.',
      one: '1 referencia de bloque actualizada.',
      zero: 'Nada que actualizar.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Comando: $name';
  }

  @override
  String get historyCancel => '*Cancelar*';

  @override
  String historyUndid(String label) {
    return 'Deshecho: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Comando desconocido \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Entrada no válida \"$input\".';
  }

  @override
  String get undoEdit => 'Edición';

  @override
  String get undoAdd => 'Añadir';

  @override
  String get undoProperties => 'Propiedades';

  @override
  String get undoGripEdit => 'Edición con pinzamientos';

  @override
  String get promptAreaObject => 'Seleccione un objeto cerrado';

  @override
  String get keywordObject => 'Objeto';

  @override
  String noteArea(String area, String perimeter) {
    return 'Área $area, perímetro $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Área total $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Ese objeto no está cerrado, así que no tiene área.';

  @override
  String get helpArea => 'Mide un área y su perímetro';

  @override
  String get helpFind => 'Busca texto en el dibujo';

  @override
  String get findHint => 'Buscar texto';

  @override
  String get findNoMatches => 'Sin resultados';

  @override
  String get findPrevious => 'Resultado anterior (Shift+Enter)';

  @override
  String get findNext => 'Resultado siguiente (Enter)';

  @override
  String get findClose => 'Cerrar (Esc)';

  @override
  String get keywordAngle => 'Ángulo';

  @override
  String get keywordDiameter => 'Diámetro';

  @override
  String get keywordDirection => 'Dirección';

  @override
  String get keywordHalfwidth => 'Mitad de grosor';

  @override
  String get keywordLength => 'Longitud';

  @override
  String get keywordPoints => 'Puntos';

  @override
  String get keywordReference => 'Referencia';

  @override
  String get keywordSecond => 'Segundo punto';

  @override
  String get keywordWidth => 'Grosor';

  @override
  String get promptCircleFirst => 'Precise primer punto del círculo';

  @override
  String get promptCircleSecond => 'Precise segundo punto del círculo';

  @override
  String get promptCircleThird => 'Precise tercer punto del círculo';

  @override
  String get promptDiameter =>
      'Precise diámetro (escriba un valor o designe un punto)';

  @override
  String get promptDiameterFirst => 'Precise primer extremo del diámetro';

  @override
  String get promptDiameterSecond => 'Precise segundo extremo del diámetro';

  @override
  String promptWidthStart(String width) {
    return 'Precise grosor inicial <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Precise grosor final <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Precise mitad de grosor inicial <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Precise mitad de grosor final <$width>';
  }

  @override
  String get promptSegmentLength => 'Precise longitud del segmento';

  @override
  String get promptArcAngle => 'Precise ángulo incluido';

  @override
  String get promptArcRadius => 'Precise radio del arco';

  @override
  String get promptArcDirection => 'Precise dirección inicial del arco';

  @override
  String get promptChordLength => 'Precise longitud de la cuerda';

  @override
  String get promptChordDirection => 'Precise dirección de la cuerda';

  @override
  String get promptReferenceAngle => 'Precise ángulo de referencia <0>';

  @override
  String get promptReferenceLength => 'Precise longitud de referencia <1>';

  @override
  String get promptNewAngle => 'Precise ángulo nuevo';

  @override
  String get promptNewLength => 'Precise longitud nueva';

  @override
  String notePolylineWidth(String width) {
    return 'El grosor de línea actual es $width';
  }

  @override
  String get keywordAll => 'Todo';

  @override
  String get keywordLast => 'Último';

  @override
  String get keywordPrevious => 'Previo';

  @override
  String get keywordExtents => 'Extensión';

  @override
  String get promptZoom =>
      'Arrastre un rectángulo o escriba una escala, como 2x';

  @override
  String get keywordFence => 'Borde';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Salir';

  @override
  String get promptStretchPoint => 'Precise punto de estiramiento';

  @override
  String get promptRemoveObjects =>
      'Designe objetos que quitar de la selección';

  @override
  String get commandLengthen => 'Longitud';

  @override
  String get commandDivide => 'Dividir';

  @override
  String get commandMeasure => 'Graduar';

  @override
  String get commandAlign => 'Alinear';

  @override
  String get helpLengthen =>
      'Cambiar la longitud de líneas, arcos y polilíneas';

  @override
  String get helpDivide => 'Poner puntos entre partes iguales de un objeto';

  @override
  String get helpMeasure =>
      'Poner puntos a distancias iguales a lo largo de un objeto';

  @override
  String get helpAlign =>
      'Desplazar y girar objetos para alinearlos con puntos';

  @override
  String get keywordDelta => 'Incremento';

  @override
  String get keywordDynamic => 'Dinámica';

  @override
  String get keywordPercent => 'Porcentaje';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Elija cómo cambiar la longitud o designe un objeto para verla';

  @override
  String get promptLengthenSelect =>
      'Designe objeto que cambiar (Enter para terminar)';

  @override
  String get promptLengthenEnd => 'Precise nuevo punto final';

  @override
  String get promptLengthenDelta => 'Indique cambio de longitud';

  @override
  String get promptLengthenDeltaAngle => 'Indique cambio de ángulo';

  @override
  String get promptLengthenPercent =>
      'Indique porcentaje de la longitud actual';

  @override
  String get promptLengthenTotal => 'Indique longitud total';

  @override
  String get promptLengthenTotalAngle => 'Indique ángulo total';

  @override
  String noteLength(String length) {
    return 'Longitud $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Longitud $length, ángulo incluido $angle';
  }

  @override
  String get noteLengthenFailed => 'El objeto no puede tener esa longitud';

  @override
  String get noteLengthenUnsupported =>
      'Solo se pueden alargar líneas, arcos y polilíneas abiertas';

  @override
  String get noteLengthenArcsOnly =>
      'Solo los arcos se pueden alargar por ángulo';

  @override
  String get promptDivideSelect => 'Designe objeto que dividir';

  @override
  String get promptDivideCount => 'Indique número de segmentos';

  @override
  String get promptMeasureSelect => 'Designe objeto que graduar';

  @override
  String get promptMeasureStep => 'Indique longitud del segmento';

  @override
  String get noteDivideUnsupported =>
      'No se pueden colocar puntos a lo largo de ese objeto';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Puntos añadidos: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Precise primer punto de origen';

  @override
  String get promptAlignTo1 => 'Precise primer punto de destino';

  @override
  String get promptAlignFrom2 =>
      'Precise segundo punto de origen (Enter para solo desplazar)';

  @override
  String get promptAlignTo2 => 'Precise segundo punto de destino';

  @override
  String get promptAlignFrom3 =>
      'Precise tercer punto de origen (Enter para continuar)';

  @override
  String get promptAlignTo3 => 'Precise tercer punto de destino';

  @override
  String get promptAlignScale =>
      '¿Escalar objetos según los puntos de alineación? <No>';

  @override
  String get helpMview =>
      'Mostrar el modelo en una presentación, en una ventana gráfica';

  @override
  String get keywordFit => 'Ajustar';

  @override
  String get noteViewportOnLayout =>
      'Las ventanas gráficas van en una presentación. Abra primero una presentación.';

  @override
  String get commandSelectSimilar => 'Seleccionar similares';

  @override
  String get commandIsolateObjects => 'Aislar objetos';

  @override
  String get commandHideObjects => 'Ocultar objetos';

  @override
  String get commandShowHidden => 'Mostrar objetos ocultos';

  @override
  String get helpSelectSimilar =>
      'Seleccionar objetos similares a los designados';

  @override
  String get helpIsolateObjects => 'Ocultar todo salvo los objetos designados';

  @override
  String get helpLayiso => 'Mostrar solo las capas de los objetos designados';

  @override
  String get helpLayuniso => 'Recuperar las capas que LAYISO ocultó o bloqueó';

  @override
  String get helpLayoff => 'Desactivar las capas de los objetos designados';

  @override
  String get keywordSettings => 'Configuración';

  @override
  String get keywordOff => 'Desactivar';

  @override
  String promptSimilarBy(String properties) {
    return 'Mismo tipo y: $properties';
  }

  @override
  String get promptLayisoOthers => 'Otras capas';

  @override
  String get noteNothingHidden => 'No hay objetos ocultos';

  @override
  String get noteNoIsolatedLayers => 'No hay capas que recuperar';

  @override
  String get keywordLayer => 'Capa';

  @override
  String get keywordColor => 'Color';

  @override
  String get keywordLinetype => 'Tipo de línea';

  @override
  String get keywordLineweight => 'Grosor de línea';

  @override
  String get keywordName => 'Nombre';

  @override
  String get keywordLock => 'Bloquear';

  @override
  String get commandDonut => 'Arandela';

  @override
  String get helpSpline => 'Curva suave por puntos';

  @override
  String get helpXline => 'Línea auxiliar sin extremos';

  @override
  String get helpRay => 'Línea que empieza en un punto y no termina';

  @override
  String get helpDonut => 'Anillo o disco relleno';

  @override
  String get helpList => 'Mostrar capa, posición y tamaño de objetos';

  @override
  String get helpId => 'Mostrar las coordenadas de un punto';

  @override
  String get helpCal => 'Calcular una operación';

  @override
  String get promptExpression => 'Escriba una operación';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertical';

  @override
  String get keywordBisect => 'Bisectriz';

  @override
  String get keywordThrough => 'Punto a atravesar';

  @override
  String get keywordMethod => 'Método';

  @override
  String get keywordFitPoints => 'Ajuste';

  @override
  String get keywordControl => 'Control';

  @override
  String get promptThroughPoint => 'Precise punto a atravesar';

  @override
  String get promptXlineAngle => 'Indique ángulo de la línea <0>';

  @override
  String get promptSelectLine => 'Designe una línea recta';

  @override
  String get promptAngleVertex => 'Precise vértice del ángulo';

  @override
  String get promptAngleStart => 'Precise punto inicial del ángulo';

  @override
  String get promptAngleEnd => 'Precise punto final del ángulo';

  @override
  String get promptOffsetOrThrough =>
      'Precise distancia de desfase <Punto a atravesar>';

  @override
  String get noteNotALine => 'Ese objeto no es una línea recta';

  @override
  String get promptSplineMethod =>
      '¿Dibujar por puntos de ajuste o con vértices de control?';

  @override
  String get promptFirstControlPoint => 'Precise primer vértice de control';

  @override
  String get promptNextControlPoint => 'Precise siguiente vértice de control';

  @override
  String get promptStartTangent =>
      'Precise tangente inicial (Enter para un extremo natural)';

  @override
  String get promptEndTangent =>
      'Precise tangente final (Enter para un extremo natural)';

  @override
  String promptDonutInner(String diameter) {
    return 'Precise diámetro interior <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Precise diámetro exterior <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Precise centro de la arandela (Enter para terminar)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objetos: $countString, longitud total $length';
  }

  @override
  String get helpDimradius => 'Radio de un círculo o arco';

  @override
  String get helpDimdiameter => 'Diámetro de un círculo o arco';

  @override
  String get helpDimangular =>
      'Ángulo entre líneas, de un arco o en un vértice';

  @override
  String get helpDimordinate => 'Coordenada X o Y de un punto';

  @override
  String get helpDimcontinue => 'Cotas en serie a partir de la última';

  @override
  String get helpDimbaseline => 'Cotas con el mismo origen que la última';

  @override
  String get keywordAligned => 'Alineada';

  @override
  String get keywordAngular => 'Angular';

  @override
  String get keywordOrdinate => 'Coordenada';

  @override
  String get keywordContinue => 'Continua';

  @override
  String get keywordBaseline => 'Línea base';

  @override
  String get keywordSelect => 'Designar';

  @override
  String get keywordXdatum => 'Coordenada X';

  @override
  String get keywordYdatum => 'Coordenada Y';

  @override
  String get promptDimArc => 'Designe arco o círculo';

  @override
  String get promptDimAngle =>
      'Designe arco, círculo o línea (Intro para indicar un vértice)';

  @override
  String get promptDimSecondLine => 'Designe segunda línea';

  @override
  String get promptDimVertex => 'Precise vértice del ángulo';

  @override
  String get promptDimAngleFirst => 'Precise primer punto final del ángulo';

  @override
  String get promptDimAngleSecond => 'Precise segundo punto final del ángulo';

  @override
  String get promptDimArcLocation => 'Precise ubicación del arco de cota';

  @override
  String get promptDimFeature => 'Precise el punto que se va a acotar';

  @override
  String get promptDimLeaderEnd => 'Precise punto final de la directriz';

  @override
  String get promptDimSelect =>
      'Designe la cota desde la que continuar, cerca del extremo que se va a usar';

  @override
  String get noteDimArc => 'Designe un arco o un círculo.';

  @override
  String get noteDimAngle => 'Designe un arco, un círculo o una línea.';

  @override
  String get noteDimLine => 'Designe una línea.';

  @override
  String get noteDimParallel =>
      'Esas líneas son paralelas, así que no forman ningún ángulo.';

  @override
  String get noteDimNone =>
      'Todavía no hay ninguna cota desde la que continuar.';

  @override
  String get noteDimContinue =>
      'Las cotas de radio y diámetro no se pueden continuar.';

  @override
  String get commandPedit => 'Editar polilínea';

  @override
  String get helpPedit =>
      'Editar una polilínea: unir, grosor, vértices, curvas';

  @override
  String get keywordOpen => 'Abrir';

  @override
  String get keywordDecurve => 'Enderezar';

  @override
  String get keywordReverse => 'Invertir';

  @override
  String get keywordAddVertex => 'Añadir vértice';

  @override
  String get keywordRemoveVertex => 'Quitar vértice';

  @override
  String get keywordMultiple => 'Múltiple';

  @override
  String get promptPedit => 'Designe una polilínea, línea o arco';

  @override
  String get promptPeditOption => 'Elija qué cambiar (Enter para terminar)';

  @override
  String get promptPeditWidth =>
      'Precise nuevo grosor para todos los segmentos';

  @override
  String get promptAddVertex =>
      'Haga clic en la polilínea donde añadir un vértice (Enter al acabar)';

  @override
  String get promptPlaceVertex => 'Precise la posición del nuevo vértice';

  @override
  String get promptRemoveVertex =>
      'Haga clic en el vértice que quiere quitar (Enter al acabar)';

  @override
  String get notePeditUnsupported =>
      'Solo se pueden editar así polilíneas, líneas y arcos';

  @override
  String get notePeditNoCurve => 'Una curva necesita al menos tres puntos';

  @override
  String get noteVertexNeeded =>
      'La polilínea necesita los vértices que le quedan';

  @override
  String get osnapTangent => 'Tangente';

  @override
  String get osnapNone => 'Ninguno';

  @override
  String noteNoSnap(String snap) {
    return 'No se encuentra aquí: $snap';
  }

  @override
  String get noteHeightIgnored => 'Se ha ignorado el valor Z';

  @override
  String get helpMspace =>
      'Trabajar en el modelo dentro de una ventana gráfica de la presentación';

  @override
  String get helpPspace => 'Volver de una ventana gráfica a la presentación';

  @override
  String get noteNoViewport =>
      'Esta presentación no tiene ninguna ventana gráfica en la que trabajar. Dibuje una con MVIEW.';

  @override
  String get freezeInViewport => 'Inutilizar en esta ventana gráfica';

  @override
  String get thawInViewport => 'Reutilizar en esta ventana gráfica';

  @override
  String get keywordStyle => 'Estilo';

  @override
  String get newLayout => 'Nueva presentación';

  @override
  String get copyLayout => 'Copiar presentación';

  @override
  String get renameLayout => 'Cambiar nombre de presentación';

  @override
  String get deleteLayout => 'Eliminar presentación';

  @override
  String get pageSetup => 'Configurar página';

  @override
  String get layoutMenu => 'Opciones de presentación';

  @override
  String get layoutNameTaken => 'Ya existe una presentación con ese nombre';

  @override
  String get layoutNameInvalid =>
      'Un nombre no puede tener más de 255 caracteres ni contener < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Nube de revisión';

  @override
  String get commandOverkill => 'Quitar duplicados';

  @override
  String get commandPurge => 'Limpiar';

  @override
  String get helpCloud => 'Nube de revisión alrededor de un cambio';

  @override
  String get helpOverkill => 'Quitar objetos duplicados y superpuestos';

  @override
  String get helpPurge => 'Quitar bloques, capas y estilos que nada usa';

  @override
  String get keywordArcLength => 'Longitud de arco';

  @override
  String get keywordRectangular => 'Rectangular';

  @override
  String get keywordPolygonal => 'Poligonal';

  @override
  String get keywordBlocks => 'Bloques';

  @override
  String get keywordLayers => 'Capas';

  @override
  String get keywordLinetypes => 'Tipos de línea';

  @override
  String get keywordTextStyles => 'Estilos de texto';

  @override
  String get keywordDimStyles => 'Estilos de cota';

  @override
  String promptCloudArc(String length) {
    return 'Precise longitud de arco <$length>';
  }

  @override
  String get promptCloudObject => 'Designe el objeto que se convertirá en nube';

  @override
  String get promptPurge => 'Elija qué quitar (Enter para terminar)';

  @override
  String get noteCloudUnsupported => 'Ese objeto no se puede convertir en nube';

  @override
  String get noteNoDuplicates =>
      'No se han encontrado objetos duplicados ni superpuestos';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicados quitados: $duplicatesString, unidos a otros: $joinedString';
  }

  @override
  String get noteNothingUnused => 'No hay nada sin usar que quitar';

  @override
  String noteUnused(String list) {
    return 'Sin usar: $list';
  }

  @override
  String notePurged(String list) {
    return 'Quitado: $list';
  }

  @override
  String get promptBlocksAlong =>
      '¿Girar los bloques siguiendo el objeto? <Sí>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Bloques añadidos: $countString';
  }

  @override
  String get commandClipViewport => 'Recortar ventana gráfica';

  @override
  String get helpVpclip => 'Recortar una ventana gráfica con otra forma';

  @override
  String get promptViewport => 'Seleccione una ventana gráfica';

  @override
  String get promptViewportShape =>
      'Seleccione un objeto cerrado como borde de la ventana gráfica';

  @override
  String get noteViewportShape =>
      'Una ventana gráfica se puede recortar con una polilínea cerrada, un círculo, una elipse o una spline cerrada que esté plana sobre la hoja.';

  @override
  String get keywordDelete => 'Suprimir';

  @override
  String get promptLeaderStart => 'Precise a qué apunta la flecha';

  @override
  String get promptLeaderNext =>
      'Precise punto siguiente (Intro para escribir la nota)';

  @override
  String get promptLeaderText => 'Escriba la nota (Intro para ninguna)';

  @override
  String get helpLeader => 'Flecha con una nota';

  @override
  String get promptPolyline2d => 'Designe una polilínea 2D';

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

    return 'Esquinas modificadas: $doneString, sin cambios: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER funciona con líneas y con dos segmentos de una misma polilínea 2D.';

  @override
  String get keywordArea => 'Área';

  @override
  String get keywordDimensions => 'Dimensiones';

  @override
  String promptLineWidth(String width) {
    return 'Precise grosor de línea <$width>';
  }

  @override
  String get promptRectArea => 'Indique el área del rectángulo';

  @override
  String get promptRectWidth => 'Precise la anchura del rectángulo';

  @override
  String get promptRectHeight => 'Precise la altura del rectángulo';

  @override
  String get promptRectSide =>
      'Haga clic en el lado de la esquina donde va el rectángulo';

  @override
  String get keywordTwoTangents => '2 tangentes, radio';

  @override
  String get keywordThreeTangents => '3 tangentes';

  @override
  String get promptTangentFirst =>
      'Designe el primer objeto que toca el círculo';

  @override
  String get promptTangentSecond =>
      'Designe el segundo objeto que toca el círculo';

  @override
  String get promptTangentThird =>
      'Designe el tercer objeto que toca el círculo';

  @override
  String promptTangentRadius(String radius) {
    return 'Precise radio del círculo <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Un círculo puede tocar líneas, arcos, círculos y polilíneas 2D.';

  @override
  String get noteNoTangentCircle => 'Ningún círculo así toca estos objetos.';

  @override
  String get commandExtrude => 'Extruir';

  @override
  String get commandRevolve => 'Revolucionar';

  @override
  String get commandSweep => 'Barrer';

  @override
  String get commandLoft => 'Solevar';

  @override
  String get helpExtrude => 'Crear un sólido elevando un contorno';

  @override
  String get helpRevolve =>
      'Crear un sólido girando un contorno alrededor de un eje';

  @override
  String get helpSweep =>
      'Crear un sólido llevando un contorno a lo largo de una trayectoria';

  @override
  String get helpLoft =>
      'Crear un sólido entre contornos situados uno sobre otro';

  @override
  String get keywordTaper => 'Inclinación';

  @override
  String promptExtrudeHeight(String height) {
    return 'Precise la altura de extrusión <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Precise el ángulo de inclinación <$angle>';
  }

  @override
  String get promptAxisStart => 'Precise el inicio del eje';

  @override
  String get promptAxisEnd => 'Precise el final del eje';

  @override
  String get promptAxisObject => 'Designe una línea como eje';

  @override
  String promptRevolveAngle(String angle) {
    return 'Precise el ángulo de revolución <$angle>';
  }

  @override
  String get promptSweepPath => 'Designe la trayectoria de barrido';

  @override
  String get notePathUnsupported =>
      'Una trayectoria puede ser una línea, una curva, una hélice o una polilínea 2D. Las polilíneas 3D y las líneas inclinadas aún no funcionan.';

  @override
  String get promptLoftSection =>
      'Designe contornos cerrados de abajo arriba (Intro al terminar)';

  @override
  String get promptLoftTip => 'Precise el punto donde termina el sólido';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Precise la altura del contorno $number sobre el anterior <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Se necesita un contorno cerrado: un círculo, una polilínea cerrada, o líneas y arcos que se unan.';

  @override
  String noteSolidFailed(String reason) {
    return 'No se puede crear el sólido: $reason';
  }

  @override
  String get commandUnion => 'Unión';

  @override
  String get commandSubtract => 'Diferencia';

  @override
  String get commandIntersect => 'Intersección';

  @override
  String get helpUnion => 'Unir sólidos en uno';

  @override
  String get helpSubtract => 'Restar sólidos de otros';

  @override
  String get helpIntersect =>
      'Conservar solo lo que los sólidos tienen en común';

  @override
  String get promptSolidsToCombine =>
      'Designe los sólidos que desea combinar (Intro al terminar)';

  @override
  String get promptSolidsToCutAway =>
      'Designe los sólidos que se van a restar (Intro al terminar)';

  @override
  String get noteNeedsSolids => 'No se han designado suficientes sólidos.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Omitidos: $countString. No se pueden combinar piezas de chapa, piezas reflejadas o estiradas ni otros objetos.';
  }

  @override
  String get noteSeenFromEdge =>
      'Gire un poco la vista: el plano de dibujo se ve de canto';

  @override
  String get showAllLayers => 'Mostrar todas las capas';

  @override
  String get hideAllLayers => 'Ocultar todas las capas';

  @override
  String get promptPartsToCutFrom =>
      'Seleccione sólidos o una pieza de chapa de los que cortar (Intro al terminar)';

  @override
  String get noteSheetAlone =>
      'La chapa se corta pieza a pieza. Las demás piezas se han omitido.';

  @override
  String get commandScanAlign => 'Alinear escaneo';

  @override
  String get helpScanAlign =>
      'Nivelar un escaneo 3D, ponerlo a escuadra y en el cero';

  @override
  String get promptScanLevel =>
      'Haga clic en el suelo u otra superficie para nivelarla, o pulse Intro para omitir';

  @override
  String get promptScanSquare =>
      'Haga clic en una pared o un lado para ponerlo a escuadra con X e Y, o pulse Intro para omitir';

  @override
  String get promptScanZero =>
      'Haga clic en el punto que irá en X 0, Y 0, o pulse Intro para terminar';

  @override
  String get promptScanLooking => 'Buscando el suelo y las paredes…';

  @override
  String get keywordAutomatic => 'Automático';

  @override
  String get noteNeedsScan => 'Haga clic en un escaneo 3D, en la vista 3D';

  @override
  String get noteScanNotFlat => 'No se encontró ninguna superficie plana ahí';

  @override
  String get noteScanNotUpright =>
      'Eso es horizontal. Haga clic en algo vertical.';

  @override
  String measureGap(String length) {
    return 'Entre superficies $length';
  }

  @override
  String get helpMove3d =>
      'Desplazar objetos en cualquier dirección, también hacia arriba y abajo';

  @override
  String get helpRotate3d =>
      'Girar objetos alrededor de un eje que pasa por un punto';

  @override
  String get helpRotateAxis =>
      'Girar objetos alrededor de cualquier recta del espacio';

  @override
  String get helpScale3d => 'Escalar objetos respecto a un punto del espacio';

  @override
  String get helpMirror3d => 'Reflejar objetos en cualquier plano';

  @override
  String get helpArray3d =>
      'Copiar objetos en filas, columnas y niveles, o alrededor de un eje';

  @override
  String get promptAxisThrough => 'Precise un punto del eje';

  @override
  String get promptAxisCurve => 'Designe una línea, un círculo o un arco';

  @override
  String get promptAxisDirection => 'Precise la dirección del eje';

  @override
  String get promptAngleOrStart => 'Precise ángulo de rotación o punto inicial';

  @override
  String get promptPlaneFirst =>
      'Precise el primer punto del plano de simetría';

  @override
  String get promptPlaneSecond =>
      'Precise el segundo punto del plano de simetría';

  @override
  String get promptPlaneThird =>
      'Precise el tercer punto del plano de simetría';

  @override
  String get promptPlaneThrough => 'Precise un punto del plano';

  @override
  String get promptPlaneFacing => 'Precise un punto hacia el que mira el plano';

  @override
  String get promptPlaneObject =>
      'Designe un círculo, arco, polilínea plana o cara';

  @override
  String get promptArrayType => 'Precise el tipo de matriz';

  @override
  String get promptArrayLevels => 'Indique número de niveles <1>';

  @override
  String get promptArrayLevelGap => 'Precise la distancia entre niveles';

  @override
  String get promptArrayTurn => '¿Girar las copias?';

  @override
  String get noteNoAxis => 'Ese objeto no tiene eje';

  @override
  String get noteNoPlane => 'Ese objeto no es plano';

  @override
  String get keywordXaxis => 'Eje X';

  @override
  String get keywordYaxis => 'Eje Y';

  @override
  String get keywordZaxis => 'Eje Z';

  @override
  String get keywordFree => 'Libre';

  @override
  String get keywordView => 'Vista';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Cortar escaneo';

  @override
  String get helpScanSlice =>
      'Cortar un escaneo 3D en líneas, arcos y círculos';

  @override
  String get promptScanSlice =>
      'Haga clic en el escaneo a la altura del corte, o escriba la altura';

  @override
  String get promptScanSliceFrom =>
      'Haga clic en un punto por el que pase el corte vertical';

  @override
  String get promptScanSliceTo =>
      'Haga clic en un segundo punto para el corte vertical';

  @override
  String get promptScanThickness =>
      'Escriba el grosor de la capa de puntos, o pulse Intro para automático';

  @override
  String get promptScanCutting => 'Buscando líneas y arcos…';

  @override
  String get keywordUpright => 'Vertical';

  @override
  String get keywordLevel => 'Horizontal';

  @override
  String get keywordThickness => 'Grosor';

  @override
  String get noteScanNothingCut =>
      'No se encontraron líneas ahí. Pruebe con otra altura o lugar.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contornos dibujados',
      one: '1 contorno dibujado',
    );
    return '$_temp0 en la capa Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Las piezas de chapa no se escalan: cambie sus medidas';

  @override
  String get noteDimUnsure =>
      'En esta vista no se puede saber la medida real entre estos puntos, por eso la cota muestra un signo de interrogación rojo. Elija puntos en aristas de la pieza o una vista que la muestre de frente.';

  @override
  String get noteDimAtAngle =>
      'Esta vista está inclinada, así que la medida es la de la hoja. Elija ambos puntos en aristas del modelo para obtener la medida real.';

  @override
  String get commandHelix => 'Hélice';

  @override
  String get helpHelix =>
      'Dibujar una hélice para barrer un muelle o una rosca a lo largo de ella';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Precise el radio superior <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Precise el diámetro superior <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Precise la altura de la hélice <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Precise el número de vueltas <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Precise la altura de cada vuelta <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Una hélice puede tener hasta 500 vueltas.';

  @override
  String get keywordTurns => 'Vueltas';

  @override
  String get keywordPitch => 'Paso';

  @override
  String get keywordLeftHand => 'A izquierdas';

  @override
  String get keywordRightHand => 'A derechas';

  @override
  String get noteFitsRefuse =>
      'Los encajes no lo permiten: no se ha movido nada';

  @override
  String get noteFitsShort => 'Los encajes no han dejado que llegue hasta ahí';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Piezas encajadas que se han movido también: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Piezas que han perdido sus encajes: $countString';
  }

  @override
  String get commandViewportSettings => 'Ajustes de la ventana gráfica';

  @override
  String get helpVpset =>
      'Nombre, escala, vista y bloqueo de una ventana gráfica';

  @override
  String get promptViewportSetting => 'Qué cambiar';

  @override
  String get promptViewportName => 'Nombre de la ventana gráfica';

  @override
  String get promptViewportScale => 'Escala, por ejemplo 1:50';

  @override
  String get promptViewportView => 'Desde dónde mirar';

  @override
  String get noteViewportLocked =>
      'La ventana gráfica está bloqueada. Desbloquéela para cambiar la escala o la vista.';

  @override
  String get keywordOn => 'Activar';

  @override
  String get keywordUnlock => 'Desbloquear';

  @override
  String get viewCurrent => 'Vista 3D actual';

  @override
  String get viewTop => 'Superior';

  @override
  String get viewBottom => 'Inferior';

  @override
  String get viewFront => 'Frontal';

  @override
  String get viewBack => 'Posterior';

  @override
  String get viewLeft => 'Izquierda';

  @override
  String get viewRight => 'Derecha';

  @override
  String get viewSouthwest => 'Isométrico suroeste';

  @override
  String get viewSoutheast => 'Isométrico sureste';

  @override
  String get viewNortheast => 'Isométrico noreste';

  @override
  String get viewNorthwest => 'Isométrico noroeste';

  @override
  String get commandViewBase => 'Vista 2D';

  @override
  String get commandViewProj => 'Vista proyectada';

  @override
  String get commandFlatshot => 'Líneas planas';

  @override
  String get helpViewBase =>
      'Dibujar piezas 3D desde un lado y luego los lados contiguos';

  @override
  String get helpViewProj => 'Dibujar los lados contiguos a una vista 2D';

  @override
  String get helpFlatshot =>
      'Dibujar piezas 3D como se ven ahora, en líneas simples';

  @override
  String get promptSelectParts =>
      'Seleccione piezas 3D o pulse Intro para todo el modelo';

  @override
  String get promptViewSide => 'Elija el lado que se mira';

  @override
  String promptViewScale(String scale) {
    return 'Precise la escala de la vista, por ejemplo 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Seleccione una vista 2D';

  @override
  String get promptViewPosition => 'Precise la posición de la vista';

  @override
  String get promptProjectedView =>
      'Precise la posición de una vista proyectada o pulse Intro para terminar';

  @override
  String get noteNoParts => 'No hay piezas 3D que dibujar';

  @override
  String get noteHiddenLinesOn => 'Se mostrarán las líneas ocultas';

  @override
  String get noteHiddenLinesOff => 'No se mostrarán las líneas ocultas';

  @override
  String get noteTangentLinesOn => 'Se mostrarán las líneas tangentes';

  @override
  String get noteTangentLinesOff => 'No se mostrarán las líneas tangentes';

  @override
  String noteNotAScale(String text) {
    return '$text no es una escala';
  }

  @override
  String get keywordOrientation => 'Orientación';

  @override
  String get keywordHidden => 'Líneas ocultas';

  @override
  String get keywordTangent => 'Líneas tangentes';

  @override
  String get keywordThirdAngle => 'Tercer ángulo';

  @override
  String get keywordFirstAngle => 'Primer ángulo';

  @override
  String get keywordSwIso => 'Isométrico suroeste';

  @override
  String get keywordSeIso => 'Isométrico sureste';

  @override
  String get keywordNeIso => 'Isométrico noreste';

  @override
  String get keywordNwIso => 'Isométrico noroeste';

  @override
  String get promptExtrudeFrom =>
      'Precise un punto y luego cuánto se desplaza de lado el otro extremo';

  @override
  String get promptExtrudeTo =>
      'Precise adónde va el otro extremo desde ese punto';

  @override
  String get promptExtrudePath =>
      'Seleccione una línea inclinada o una curva que seguir';

  @override
  String get keywordPath => 'Trayectoria';

  @override
  String get keywordSmooth => 'Suave';

  @override
  String get keywordStraight => 'Recto';

  @override
  String get keywordNormal => 'Extremos perpendiculares';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count cotas de presentaciones ya no corresponden al modelo. Están marcadas en rojo: arrastre sus extremos a su sitio.',
      one: '1 cota de una presentación ya no corresponde al modelo. Está marcada en rojo: arrastre sus extremos a su sitio.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Vista en sección';

  @override
  String get helpViewSection =>
      'Cortar las piezas por una línea en una vista 2D';

  @override
  String get promptSectionStart => 'Precise el inicio de la línea de corte';

  @override
  String get promptSectionNext =>
      'Precise el punto siguiente de la línea de corte';

  @override
  String get promptSectionMiddle =>
      'Precise dónde termina el corte, en el centro de las piezas';

  @override
  String get promptSectionPosition =>
      'Precise la posición de la vista en sección';

  @override
  String get keywordFullSection => 'Sección completa';

  @override
  String get keywordHalfSection => 'Media sección';

  @override
  String get keywordSteppedSection => 'Sección escalonada';

  @override
  String get commandScanFit => 'Ajustar pieza al escaneo';

  @override
  String get helpScanFit =>
      'Ajustar una pieza de chapa editable a su escaneo 3D';

  @override
  String get commandScanCompare => 'Comparar escaneo con piezas';

  @override
  String get helpScanCompare =>
      'Mostrar en color a qué distancia está un escaneo 3D de las piezas';

  @override
  String get keywordRound => 'Redondear';

  @override
  String get keywordOtherside => 'Otro lado';

  @override
  String promptScanFit(String size) {
    return 'Pulse Intro para ajustar una pieza de chapa al escaneo, con medidas redondeadas a $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Haga clic en el escaneo al que ajustar una pieza de chapa, con medidas redondeadas a $size';
  }

  @override
  String get promptScanFitRound =>
      'Escriba a cuánto redondear las medidas, o 0 para dejarlas como se midieron';

  @override
  String get promptScanFitThickness =>
      'Escriba el espesor de la chapa, o pulse Intro para medirlo';

  @override
  String get promptScanFitting => 'Buscando caras planas, pliegues y agujeros…';

  @override
  String get promptScanComparing =>
      'Midiendo la distancia del escaneo a las piezas…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Chapa de $thickness de espesor (medido $measured), pliegues: $bends, agujeros: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Chapa de $thickness de espesor, pliegues: $bends, agujeros: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'La mitad del escaneo está a menos de $half de la pieza, el 95 % a menos de $most';
  }

  @override
  String get noteScanUnproven =>
      'Aún no probado con escaneos reales. Compruebe las medidas en la pieza real antes de fabricar nada.';

  @override
  String get noteScanSideUnknown =>
      'El escaneo no muestra de qué lado está el material. Si es incorrecto, deshaga y use «Otro lado».';

  @override
  String get noteScanOtherSideOn => 'El material va al otro lado del escaneo';

  @override
  String get noteScanOtherSideOff =>
      'El material va al lado probable del escaneo';

  @override
  String noteScanLeftOut(int count) {
    return 'Trozos planos omitidos por no encontrar un pliegue que los una: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Huecos del escaneo rellenados: $count. Compruebe que ninguno sea un agujero.';
  }

  @override
  String get noteScanFewEdges =>
      'Los bordes de la chapa apenas están en el escaneo, así que su contorno es menos seguro';

  @override
  String get noteScanOneSide =>
      'Solo un lado de la chapa está en el escaneo, así que no se puede medir su espesor';

  @override
  String get noteScanNoSheet =>
      'No se encontró ninguna chapa plana en el escaneo';

  @override
  String get noteScanNoFit => 'Ninguna pieza de chapa se ajusta al escaneo';

  @override
  String get noteScanNoPart => 'Ninguna pieza está cerca del escaneo';

  @override
  String get scanLegendInside => 'Dentro';

  @override
  String get scanLegendOutside => 'Fuera';

  @override
  String get scanLegendFar => 'El gris no está cerca de ninguna pieza';

  @override
  String get commandViewEdit => 'Editar vista';

  @override
  String get helpViewEdit => 'Cambiar las líneas y la escala de las vistas 2D';

  @override
  String get promptSelectViews => 'Designe vistas 2D';

  @override
  String get promptEditView => 'Elija qué cambiar o pulse Intro para terminar';

  @override
  String get noteNoViews =>
      'No hay ninguna vista 2D de piezas 3D entre estos objetos';

  @override
  String get noteCenterLinesOn => 'Se mostrarán los ejes';

  @override
  String get noteCenterLinesOff => 'No se mostrarán los ejes';

  @override
  String get keywordCenterLines => 'Ejes';

  @override
  String get commandFourViews => 'Cuatro vistas';

  @override
  String get helpVports =>
      'Vistas frontal, superior, lateral y desde una esquina del modelo en una presentación';

  @override
  String promptFourViews(String projection) {
    return 'Primera esquina de las cuatro vistas ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'No hay nada que mostrar en el modelo, o no hay sitio para las vistas.';

  @override
  String get commandAlignViewport => 'Alinear ventanas gráficas';

  @override
  String get helpVpalign =>
      'Alinear lo que muestra una ventana gráfica con otra';

  @override
  String get promptAlignViewportTo => 'Ventana gráfica con la que alinear';

  @override
  String get promptAlignViewport => 'Ventana gráfica que se alinea';

  @override
  String get noteViewportsNotInLine =>
      'Estas dos vistas no tienen ninguna dirección en común para alinearlas.';

  @override
  String get selectLayerObjects => 'Seleccionar sus objetos';

  @override
  String get zoomToLayer => 'Ampliar a la capa';

  @override
  String noteNothingOnLayer(String layer) {
    return 'No hay nada en la capa $layer que mostrar o seleccionar aquí.';
  }

  @override
  String get commandLayerCurrent => 'Establecer capa actual';

  @override
  String get commandToCurrentLayer => 'Mover a la capa actual';

  @override
  String get commandThawLayers => 'Reutilizar todas las capas';

  @override
  String get commandTurnOnLayers => 'Activar todas las capas';

  @override
  String get promptLayerObject => 'Designe un objeto de la capa';

  @override
  String noteCurrentLayer(String name) {
    return 'Capa actual: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'La capa actual no se puede inutilizar';

  @override
  String get commandViewportLayers => 'Capas de la ventana gráfica';

  @override
  String get helpVplayer =>
      'Ocultar o cambiar el color de capas solo en una ventana gráfica';

  @override
  String get promptViewportLayers =>
      'Haga clic en un objeto de la capa o escriba nombres de capas';

  @override
  String promptViewportLayer(String layers) {
    return '$layers en esta ventana gráfica';
  }

  @override
  String get promptLayerColor => 'Número de color (1 a 255) o rojo,verde,azul';

  @override
  String noteNoSuchLayer(String name) {
    return 'Ninguna capa se llama $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name no es un color';
  }

  @override
  String get keywordReset => 'Restablecer';

  @override
  String onlyInViewport(String viewport) {
    return 'Solo en $viewport';
  }

  @override
  String get colorInViewport => 'Color en esta ventana gráfica';

  @override
  String get colorAsLayer => 'Igual que la capa';

  @override
  String get undoRenameBlock => 'Cambiar nombre del bloque';

  @override
  String get undoDeleteBlock => 'Eliminar bloque';

  @override
  String get selectBlockCopies => 'Seleccionar sus copias';

  @override
  String get zoomToBlockCopies => 'Zoom a sus copias';

  @override
  String noteBlockNotHere(String name) {
    return 'El bloque \"$name\" no tiene aquí ninguna copia que mostrar o seleccionar.';
  }

  @override
  String get commandViewDetail => 'Vista de detalle';

  @override
  String get helpViewDetail =>
      'Dibujar una parte de una vista 2D a mayor escala';

  @override
  String get promptDetailCenter => 'Precise el centro del detalle';

  @override
  String get promptDetailRadius => 'Precise el radio del detalle';

  @override
  String get promptDetailPosition =>
      'Precise la posición de la vista de detalle';

  @override
  String get commandViewBreak => 'Vista interrumpida';

  @override
  String get helpViewBreak => 'Omitir la parte central de una vista 2D larga';

  @override
  String get promptBreakStart => 'Precise el inicio de la interrupción';

  @override
  String get promptBreakEnd => 'Precise el final de la interrupción';

  @override
  String get noteBreakTooShort =>
      'La interrupción es demasiado corta para omitir algo';

  @override
  String get keywordRestoreView => 'Restaurar';

  @override
  String get commandViewUpdate => 'Actualizar vistas';

  @override
  String get helpViewUpdate =>
      'Volver a dibujar las vistas 2D tras cambiar las piezas';

  @override
  String get promptUpdateViews => 'Designe vistas 2D o pulse Intro para todas';

  @override
  String get noteViewsUpdated => 'Las vistas están actualizadas';

  @override
  String get noteViewsKept =>
      'Las vistas de piezas que ya no existen se dejaron como estaban. Las demás están actualizadas.';

  @override
  String get commandRuledShell => 'Transición reglada';

  @override
  String get helpRuledShell =>
      'Plegar una chapa entre dos contornos, como para un conducto';

  @override
  String get keywordInside => 'Interior';

  @override
  String get keywordOutside => 'Exterior';

  @override
  String get promptRuledLower =>
      'Designe el contorno inferior, cerrado o abierto';

  @override
  String get promptRuledUpper => 'Designe el contorno superior';

  @override
  String promptRuledHeight(String distance) {
    return 'Precise la altura del contorno superior sobre el inferior <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Precise el espesor de la chapa <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Precise el radio interior de plegado <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Designe un círculo, un arco o una polilínea sin curvas libres.';

  @override
  String get noteRuledMixed =>
      'Ambos contornos deben ser cerrados, o ambos abiertos.';

  @override
  String get commandXattach => 'Enlazar dibujo';

  @override
  String get commandXref => 'Referencia externa';

  @override
  String get helpXref => 'Recargar, desenlazar o unir una referencia externa';

  @override
  String promptXrefPlace(String name) {
    return 'Precise dónde va $name';
  }

  @override
  String get promptXrefName => 'Indique el nombre de la referencia';

  @override
  String promptXrefAction(String name) {
    return '¿Qué hacer con $name?';
  }

  @override
  String get noteNoXrefs => 'Este dibujo no muestra otros archivos.';

  @override
  String noteXrefNotRead(String name) {
    return 'No se ha leído el archivo de $name.';
  }

  @override
  String get keywordReload => 'Recargar';

  @override
  String get keywordDetach => 'Desenlazar';

  @override
  String get keywordBind => 'Unir';

  @override
  String get noteSheetJoinAlone =>
      'Los sólidos se unen a una sola pieza de chapa cada vez. Las demás piezas se dejaron fuera.';

  @override
  String get commandPull => 'Empujar y tirar';

  @override
  String get helpPull =>
      'Tirar de una cara plana de un sólido hacia fuera o empujarla hacia dentro';

  @override
  String get promptPullFace => 'Seleccione una cara plana de un sólido';

  @override
  String get promptPullDistance =>
      'Indique cuánto tirar de la cara, por debajo de cero para empujarla';

  @override
  String get notePullFlat =>
      'Solo se puede tirar de las caras planas de los sólidos.';

  @override
  String get notePullSheet =>
      'No se puede tirar de las caras de las piezas de chapa. Cambie la longitud de sus pestañas.';

  @override
  String get notePullLinked =>
      'Esa pieza pertenece a otro archivo. Cámbiela allí.';

  @override
  String get notePullNone => 'No hay ningún sólido en ese punto.';

  @override
  String get commandCutView => 'Vista cortada';

  @override
  String get helpCutView =>
      'Cortar la vista 3D con un plano para ver el interior';

  @override
  String get promptCutFace =>
      'Haga clic en una cara para cortar a lo largo de ella, o dentro de un agujero para cortar por su centro';

  @override
  String get promptCutAt => 'Haga clic o escriba dónde cortar';

  @override
  String get noteCutNothing => 'No hay nada en 3D que cortar.';

  @override
  String get keywordFlip => 'Invertir';

  @override
  String get commandShell => 'Vaciar';

  @override
  String get helpShell =>
      'Vaciar un sólido dejando abiertas algunas de sus caras';

  @override
  String get promptShellFaces =>
      'Haga clic en las caras de un sólido que quedarán abiertas';

  @override
  String promptShellWall(String thickness) {
    return 'Haga clic en más caras abiertas o escriba el espesor de las paredes, menor que cero para paredes por fuera <$thickness>';
  }

  @override
  String get noteShellOther =>
      'Todas las caras tienen que ser del mismo sólido.';

  @override
  String get noteShellSheet => 'Las piezas de chapa no se pueden vaciar.';

  @override
  String get keywordClosed => 'Cerrado';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Indicar de qué están hechas las piezas, para su aspecto y peso';

  @override
  String get promptMaterialParts => 'Seleccione piezas';

  @override
  String promptMaterialNow(String material) {
    return 'Elija un material, ahora $material';
  }

  @override
  String get promptMaterial => 'Elija un material';

  @override
  String get promptMaterialName => 'Escriba el nombre del material';

  @override
  String promptMaterialDensity(String density) {
    return 'Escriba su densidad en g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Elija el brillo de la superficie';

  @override
  String get noteMaterialNone =>
      'Nada de esto es una pieza que pueda tener material.';

  @override
  String get noteMaterialDensity => 'La densidad debe ser mayor que cero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Peso: $mass kg';
  }

  @override
  String get keywordOther => 'Otro';

  @override
  String get keywordNone => 'Ninguno';

  @override
  String get keywordFinish => 'Acabado';

  @override
  String get materialSteel => 'Acero';

  @override
  String get materialStainless => 'Acero inoxidable';

  @override
  String get materialGalvanized => 'Acero galvanizado';

  @override
  String get materialPainted => 'Acero pintado';

  @override
  String get materialAluminum => 'Aluminio';

  @override
  String get materialBrass => 'Latón';

  @override
  String get materialCopper => 'Cobre';

  @override
  String get materialPlastic => 'Plástico';

  @override
  String get materialRubber => 'Goma';

  @override
  String get materialWood => 'Madera';

  @override
  String get finishPlain => 'Simple';

  @override
  String get finishMatte => 'Mate';

  @override
  String get finishGlossy => 'Brillante';

  @override
  String get finishBrushed => 'Cepillado';

  @override
  String get finishPolished => 'Pulido';

  @override
  String get commandLight => 'Luz';

  @override
  String get helpLight => 'Elegir de dónde viene la luz en la vista 3D';

  @override
  String get promptLight => 'Haga clic de dónde viene la luz';

  @override
  String promptLightSide(String angle) {
    return 'Escriba cuánto viene de la derecha, en grados, negativo para la izquierda <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Escriba su dirección en planta, en grados desde X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Escriba cuánto viene de arriba, en grados <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Escriba el brillo en tanto por ciento <$percent>';
  }

  @override
  String get noteLightNoView => 'Primero gire el dibujo en 3D.';

  @override
  String get noteLightBrightness =>
      'El brillo debe estar entre el 20 y el 300 por ciento.';

  @override
  String get keywordBrightness => 'Brillo';

  @override
  String get keywordViewer => 'Observador';

  @override
  String get keywordModel => 'Modelo';
}
