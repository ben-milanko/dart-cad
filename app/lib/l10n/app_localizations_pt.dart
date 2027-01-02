// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Visualize e edite desenhos DWG, DXF e DGN';

  @override
  String get openDrawing => 'Abrir desenho';

  @override
  String get newDrawing => 'Novo desenho';

  @override
  String get sampleModel => 'Modelo de exemplo';

  @override
  String dropHint(String shortcut) {
    return 'ou solte um arquivo aqui · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 e V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recentes';

  @override
  String get clearRecent => 'Limpar';

  @override
  String get removeFromList => 'Remover da lista';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Fechar';

  @override
  String get discardTitle => 'Descartar alterações?';

  @override
  String discardBody(String name) {
    return '$name tem alterações que não foram salvas.';
  }

  @override
  String get discard => 'Descartar';

  @override
  String overwriteTitle(String name) {
    return 'Substituir $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Será removido do arquivo: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Será salvo de forma simplificada: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Partes deste arquivo não puderam ser lidas e serão perdidas.';

  @override
  String dgnUnsaved(String items) {
    return 'Alterações que não podem ser salvas como DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Salvar como DGN é um recurso novo. Confira o arquivo salvo no MicroStation antes de confiar nele.';

  @override
  String get saveCopy => 'Salvar uma cópia…';

  @override
  String get overwrite => 'Substituir';

  @override
  String get untitled => 'Sem título';

  @override
  String get drawing => 'Desenho';

  @override
  String get dxfFileType => 'Desenho DXF';

  @override
  String get dgnFileType => 'Desenho DGN';

  @override
  String get drawingsFileType => 'Desenhos';

  @override
  String couldNotSave(String name, String error) {
    return 'Não foi possível salvar $name: $error';
  }

  @override
  String saved(String name) {
    return '$name salvo';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Não foi possível abrir o seletor de arquivos: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Não foi possível ler $name. Ele pode ter sido movido ou excluído.';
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
          'Não foi possível ler partes deste desenho ($countString erros). Veja as informações do desenho.',
      one: 'Não foi possível ler partes deste desenho (1 erro). Veja as informações do desenho.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Não é um arquivo DWG, DXF, DGN, STEP, IGES, SAT ou PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Não foi possível ler $name: $error';
  }

  @override
  String opening(String name) {
    return 'Abrindo $name…';
  }

  @override
  String get dropToOpen =>
      'Solte um arquivo DWG, DXF, DGN, STEP, IGES, SAT ou PDF para abri-lo';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Fechar';

  @override
  String repeatCommand(String command) {
    return 'Repetir $command';
  }

  @override
  String get undo => 'Desfazer';

  @override
  String undoNamed(String label) {
    return 'Desfazer $label';
  }

  @override
  String get redo => 'Refazer';

  @override
  String redoNamed(String label) {
    return 'Refazer $label';
  }

  @override
  String get deselectAll => 'Desmarcar tudo';

  @override
  String get selectAll => 'Selecionar tudo';

  @override
  String get undoPaste => 'Colar';

  @override
  String get propertiesTab => 'Propriedades';

  @override
  String get layersTab => 'Camadas';

  @override
  String get zoomOut => 'Reduzir zoom (−)';

  @override
  String get zoomIn => 'Ampliar zoom (+)';

  @override
  String get zoomExtentsHome => 'Zoom extensão (Home)';

  @override
  String get zoomExtents => 'Zoom extensão';

  @override
  String get zoomSelection => 'Zoom na seleção';

  @override
  String get propertiesAndLayers => 'Propriedades e camadas';

  @override
  String get fileMenu => 'Arquivo';

  @override
  String get openFile => 'Abrir…';

  @override
  String get save => 'Salvar';

  @override
  String get saveAsDxf => 'Salvar como DXF…';

  @override
  String get saveAsDgn => 'Salvar como DGN…';

  @override
  String get addShxFonts => 'Adicionar fontes…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fontes adicionadas',
      one: '$countString fonte adicionada',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Nenhum desses arquivos é uma fonte';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Padrão do sistema';

  @override
  String get toolSelect => 'Selecionar';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom janela (Z)';

  @override
  String get toolMeasure => 'Medir (DI)';

  @override
  String get showLineweights => 'Mostrar espessuras de linha';

  @override
  String get darkBackground => 'Fundo escuro';

  @override
  String get backgroundColors => 'Cores de fundo';

  @override
  String get colorTypedHint =>
      'Escolha uma cor ou digite uma, como #F5F0E1 ou 245,240,225. Os desenhos e as impressões não mudam.';

  @override
  String get colorBlack => 'Preto';

  @override
  String get colorCream => 'Creme';

  @override
  String get displayMenu => 'Exibição';

  @override
  String get drawingInfo => 'Informações do desenho';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Informações do desenho ($countString mensagens de leitura)',
      one: 'Informações do desenho (1 mensagem de leitura)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Desenhar e modificar';

  @override
  String get paletteDraw => 'Desenhar';

  @override
  String get paletteModify => 'Modificar';

  @override
  String get hintDragZoomBox => 'Arraste uma caixa para ampliá-la';

  @override
  String get hintMeasureFirstClick =>
      'Clique no primeiro ponto · faz snap nos vértices';

  @override
  String get hintMeasureFirstTap =>
      'Toque no primeiro ponto · faz snap nos vértices';

  @override
  String get hintMeasureSecondClick => 'Clique no segundo ponto';

  @override
  String get hintMeasureSecondTap => 'Toque no segundo ponto';

  @override
  String get doneEsc => 'Concluir (Esc)';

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
      other: '$visibleString/$totalString camadas',
      one: '$visibleString/1 camada',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selecionados';
  }

  @override
  String get statusGrid => 'GRADE';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTO';

  @override
  String get statusGridTooltip => 'Exibição da grade (F7)';

  @override
  String get statusSnapTooltip => 'Snap à grade (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Rastreamento polar, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Snap ao objeto (F3)';

  @override
  String get statusOrthoTooltip => 'Modo Orto (F8)';

  @override
  String get typeACommand => 'Digite um comando';

  @override
  String get typeAValue => 'Digite um valor';

  @override
  String get valueHint => 'Valor, x,y ou @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Formato';

  @override
  String get infoVersion => 'Versão';

  @override
  String get infoUnits => 'Unidades';

  @override
  String get infoModelEntities => 'Entidades do modelo';

  @override
  String get infoLayers => 'Camadas';

  @override
  String get infoBlocks => 'Blocos';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'Nenhum';

  @override
  String get unitsNotSet => 'Não definidas';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Polegadas',
      'feet': 'Pés',
      'miles': 'Milhas',
      'millimeters': 'Milímetros',
      'centimeters': 'Centímetros',
      'meters': 'Metros',
      'kilometers': 'Quilômetros',
      'other': 'Sem unidade',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Lido sem problemas.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mensagens de leitura ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…e mais $countString';
  }

  @override
  String get noSelection => 'Nenhuma seleção';

  @override
  String get currentLayer => 'Camada atual';

  @override
  String get selectionHelp =>
      'Selecione objetos para ver e alterar suas propriedades. Clique para selecionar, arraste da esquerda para a direita para uma janela ou da direita para a esquerda para uma seleção por cruzamento.';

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

    return 'Todos ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Geral';

  @override
  String get sectionGeometry => 'Geometria';

  @override
  String get sectionAttributes => 'Atributos';

  @override
  String get propLayer => 'Camada';

  @override
  String get propColor => 'Cor';

  @override
  String get propLinetype => 'Tipo de linha';

  @override
  String get propLineweight => 'Espessura de linha';

  @override
  String get varies => '*VARIA*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Início X';

  @override
  String get propStartY => 'Início Y';

  @override
  String get propEndX => 'Fim X';

  @override
  String get propEndY => 'Fim Y';

  @override
  String get propLength => 'Comprimento';

  @override
  String get propAngle => 'Ângulo';

  @override
  String get propCenterX => 'Centro X';

  @override
  String get propCenterY => 'Centro Y';

  @override
  String get propRadius => 'Raio';

  @override
  String get propDiameter => 'Diâmetro';

  @override
  String get propCircumference => 'Circunferência';

  @override
  String get propArea => 'Área';

  @override
  String get propStartAngle => 'Ângulo inicial';

  @override
  String get propEndAngle => 'Ângulo final';

  @override
  String get propArcLength => 'Comprimento do arco';

  @override
  String get propVertices => 'Vértices';

  @override
  String get propClosed => 'Fechada';

  @override
  String get propGlobalWidth => 'Largura global';

  @override
  String get propContents => 'Conteúdo';

  @override
  String get propHeight => 'Altura';

  @override
  String get propRotation => 'Rotação';

  @override
  String get propPosition => 'Posição';

  @override
  String get propName => 'Nome';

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
  String get propPrompt => 'Pergunta';

  @override
  String get propDefault => 'Padrão';

  @override
  String get propInvisible => 'Invisível';

  @override
  String get propConstant => 'Constante';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Extensão mín.';

  @override
  String get propExtentsMax => 'Extensão máx.';

  @override
  String get editText => 'Editar texto';

  @override
  String get editAttributes => 'Editar atributos';

  @override
  String get editDefinition => 'Editar definição de atributo';

  @override
  String hintEditingBlock(String name) {
    return 'Editando o bloco $name. As alterações aparecem em todos os lugares onde ele está.';
  }

  @override
  String get closeBlock => 'Fechar bloco';

  @override
  String get attributesNeedBlock =>
      'Selecione primeiro um bloco que tenha atributos.';

  @override
  String get editNeedsText => 'Selecione primeiro um texto.';

  @override
  String get cut => 'Recortar';

  @override
  String get sheetMetal => 'Chapa metálica';

  @override
  String get sheetNeedsOutline =>
      'Selecione primeiro um contorno fechado. As formas fechadas dentro dele viram furos.';

  @override
  String get sheetPart => 'Peça';

  @override
  String get sheetThickness => 'Espessura';

  @override
  String get sheetBendRadius => 'Raio de dobra';

  @override
  String get sheetKFactor => 'Fator K';

  @override
  String get sheetAddFlange => 'Adicionar aba';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Aba $numberString';
  }

  @override
  String get sheetDirection => 'Direção';

  @override
  String get sheetUp => 'Para cima';

  @override
  String get sheetDown => 'Para baixo';

  @override
  String get sheetBendOutside => 'Dobra externa';

  @override
  String get sheetMaterialOutside => 'Material externo';

  @override
  String get sheetMaterialInside => 'Material interno';

  @override
  String get sheetStartInset => 'Recuo inicial';

  @override
  String get sheetEndInset => 'Recuo final';

  @override
  String get sheetRelief => 'Alívio de dobra';

  @override
  String get sheetReliefNone => 'Nenhum';

  @override
  String get sheetReliefRectangular => 'Retangular';

  @override
  String get sheetReliefRound => 'Arredondado';

  @override
  String get sheetUnbend => 'Desdobrar';

  @override
  String get sheetFlat => 'Plano';

  @override
  String get sheetFolded => 'Dobrado';

  @override
  String get sheetFlatPattern => 'Planificação';

  @override
  String get sheetFlatSize => 'Tamanho';

  @override
  String get sheetBendTable => 'Tabela de dobras';

  @override
  String get sheetAllowance => 'Acréscimo';

  @override
  String get sheetDeduction => 'Dedução';

  @override
  String get sheetProblemOverlap => 'As abas se sobrepõem na planificação.';

  @override
  String get sheetProblemHoleOutside => 'Um furo ultrapassa a borda.';

  @override
  String get sheetProblemHoleNearBend =>
      'Um furo está tão perto de uma dobra que vai deformar.';

  @override
  String get sheetSquared =>
      'As paredes desta peça encontram-se com um corte inclinado através da chapa. Aqui o corte é reto, com a largura do lado interior.';

  @override
  String sheetCantMake(String reason) {
    return 'Não é possível fabricar: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Superior';

  @override
  String get sheetViewFront => 'Frontal';

  @override
  String get sheetViewRight => 'Direita';

  @override
  String get sheetOpenPart => 'Abrir peça…';

  @override
  String get sheetPlaceFlat => 'Inserir planificação no desenho';

  @override
  String get sheetExportStl => 'Exportar peça dobrada (STL)…';

  @override
  String get sheetPartFileType => 'Peças de chapa';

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
  String get printPreview => 'Visualizar';

  @override
  String get pdfSheets => 'Folhas';

  @override
  String get pdfPaper => 'Tamanho do papel';

  @override
  String get pdfPaperFromDrawing => 'Do desenho';

  @override
  String get pdfPaperFit => 'O desenho é ajustado ao tamanho do papel.';

  @override
  String get pdfColors => 'Cores';

  @override
  String get pdfColorsDrawn => 'Como no desenho';

  @override
  String get pdfColorsGray => 'Tons de cinza';

  @override
  String get pdfColorsBlack => 'Tudo em preto';

  @override
  String get pdfFileType => 'Documento PDF';

  @override
  String get preparingPdf => 'Preparando o PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Estes caracteres não puderam ser incluídos e aparecem como ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Imagens omitidas: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Não foi possível imprimir: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Adicionar bainha';

  @override
  String get sheetStartMiter => 'Meia-esquadria inicial';

  @override
  String get sheetEndMiter => 'Meia-esquadria final';

  @override
  String get sheetReliefWidth => 'Largura do alívio';

  @override
  String get sheetReliefDepth => 'Profundidade do alívio';

  @override
  String get sheetMeasure => 'Comprimento a partir de';

  @override
  String get sheetMeasureOutside => 'Faces externas';

  @override
  String get sheetMeasureTangent => 'Fim da dobra';

  @override
  String get sheetMeasureInside => 'Faces internas';

  @override
  String get sheetBendOffset => 'Deslocamento';

  @override
  String get sheetEdgeOptions => 'Opções da aresta';

  @override
  String get sheetRadiusType => 'Tipo de raio';

  @override
  String get sheetRadiusInside => 'Interno';

  @override
  String get sheetRadiusOutside => 'Externo';

  @override
  String get sheetAngleType => 'Tipo de ângulo';

  @override
  String get sheetAngleBend => 'Ângulo de dobra';

  @override
  String get sheetAngleIncluded => 'Ângulo entre as faces';

  @override
  String get sheetBendTangent => 'Tangente à dobra';

  @override
  String get sheetStartExtension => 'Extensão inicial';

  @override
  String get sheetEndExtension => 'Extensão final';

  @override
  String get sheetAsPart => 'Como a peça';

  @override
  String get sheetAddEdge => 'Dobrar outra aresta';

  @override
  String sheetHole(int number) {
    return 'Furo $number';
  }

  @override
  String get sheetRoundHole => 'Furo redondo';

  @override
  String get sheetRectangularHole => 'Furo retangular';

  @override
  String get sheetWidth => 'Largura';

  @override
  String get sheetStartCorner => 'Canto inicial';

  @override
  String get sheetEndCorner => 'Canto final';

  @override
  String get sheetCornerOpen => 'Aberto';

  @override
  String get sheetCornerMeet => 'Bordas se encontram';

  @override
  String get sheetCornerCovers => 'Cobre a outra';

  @override
  String get sheetCornerCovered => 'Coberta pela outra';

  @override
  String get sheetGap => 'Folga';

  @override
  String get sheetCloseCorners => 'Fechar cantos';

  @override
  String get propWidth => 'Largura';

  @override
  String get propViewLocked => 'Vista bloqueada';

  @override
  String get propViewOn => 'Ativada';

  @override
  String get propFrozenLayers => 'Camadas congeladas';

  @override
  String statusHidden(int count) {
    return '$count ocultos';
  }

  @override
  String get solids => 'Sólidos';

  @override
  String get solidAdd => 'Adicionar';

  @override
  String get solidBox => 'Caixa';

  @override
  String get solidWedge => 'Cunha';

  @override
  String get solidCylinder => 'Cilindro';

  @override
  String get solidCone => 'Cone';

  @override
  String get solidSphere => 'Esfera';

  @override
  String get solidTorus => 'Toro';

  @override
  String get solidExtrusion => 'Extrusão';

  @override
  String get solidRevolution => 'Revolução';

  @override
  String get solidExtrude => 'Extrudar contorno';

  @override
  String get solidRevolve => 'Revolucionar contorno';

  @override
  String get solidOutlineHint =>
      'Para extrudar ou revolucionar, selecione primeiro contornos fechados no desenho. Uma linha avulsa selecionada com eles é o eixo.';

  @override
  String get solidTopRadius => 'Raio superior';

  @override
  String get solidTubeRadius => 'Raio do tubo';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Excluir sólido';

  @override
  String get solidOpen => 'Abrir sólidos…';

  @override
  String get solidExportStep => 'Exportar STEP…';

  @override
  String get solidExportStl => 'Exportar STL…';

  @override
  String get solidNeedsOutline => 'Selecione primeiro um contorno fechado.';

  @override
  String get statusTrack => 'RASTREIO';

  @override
  String get statusTrackTooltip => 'Rastreamento de snap ao objeto (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Clique com o botão direito para configurar';
  }

  @override
  String get viewportLeave => 'Voltar à folha';

  @override
  String get textStyles => 'Estilos de texto';

  @override
  String get textStyle => 'Estilo de texto';

  @override
  String get textStyleEdit => 'Editar estilos de texto';

  @override
  String get propFont => 'Fonte';

  @override
  String get fontDefault => 'Fonte padrão';

  @override
  String get fontsOfComputer => 'Usar as fontes deste computador…';

  @override
  String get fontBold => 'Negrito';

  @override
  String get fontItalic => 'Itálico';

  @override
  String get textFixedHeight => 'Altura fixa (0: perguntar)';

  @override
  String get textWidthFactor => 'Fator de largura';

  @override
  String get textSlant => 'Inclinação (°)';

  @override
  String get dimStyles => 'Estilos de cota';

  @override
  String get dimStyle => 'Estilo de cota';

  @override
  String get dimStyleAuto => 'Automático';

  @override
  String get dimStyleNew => 'Novo estilo';

  @override
  String get dimStyleTaken => 'Já existe um estilo com esse nome.';

  @override
  String get dimStyleEdit => 'Editar estilos de cota';

  @override
  String get dimTextHeight => 'Altura do texto';

  @override
  String get dimArrowSize => 'Tamanho da seta';

  @override
  String get dimDecimals => 'Casas decimais';

  @override
  String get dimTrailingZeros => 'Mostrar zeros à direita';

  @override
  String get dimScale => 'Escala geral';

  @override
  String get dimFactor => 'Fator de medição';

  @override
  String get dimPrefix => 'Prefixo';

  @override
  String get dimSuffix => 'Sufixo';

  @override
  String get dimArrowheads => 'Pontas de seta';

  @override
  String get dimArrow => 'Seta';

  @override
  String get dimTick => 'Traço oblíquo';

  @override
  String get dimTextPlace => 'Posição do texto';

  @override
  String get dimTextAbove => 'Acima da linha';

  @override
  String get dimTextInLine => 'Na linha';

  @override
  String get dimTextBelow => 'Abaixo da linha';

  @override
  String get dimTextTurn => 'Direção do texto';

  @override
  String get dimTextAlong => 'Ao longo da linha';

  @override
  String get dimTextLevel => 'Horizontal';

  @override
  String get dimLineGap => 'Distância do objeto';

  @override
  String get dimLinePast => 'Extensão além da linha';

  @override
  String get sheetAddJog => 'Adicionar degrau';

  @override
  String sheetJog(int number) {
    return 'Degrau $number';
  }

  @override
  String get sheetJogKeeps => 'A peça mantém o tamanho';

  @override
  String get sheetJogAdds => 'Acrescenta à peça';

  @override
  String get sheetRoundStamp => 'Estampo redondo';

  @override
  String get sheetRectangularStamp => 'Estampo retangular';

  @override
  String get sheetAddLouvre => 'Veneziana';

  @override
  String sheetStamp(int number) {
    return 'Estampo $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Veneziana $number';
  }

  @override
  String get sheetDepth => 'Profundidade';

  @override
  String get sheetCornerRadius => 'Raio dos cantos';

  @override
  String get sheetOpenBottom => 'Fundo aberto';

  @override
  String get sheetMakeStamp => 'Transformar em estampo';

  @override
  String get sheetDeleteForm => 'Excluir';

  @override
  String get sheetProblemFormNoRoom =>
      'Um estampo, uma veneziana ou uma nervura está perto demais de uma borda, uma dobra, um furo ou outro elemento.';

  @override
  String get paperPortrait => 'Retrato';

  @override
  String get paperLandscape => 'Paisagem';

  @override
  String get solidUnion => 'União';

  @override
  String get solidSubtraction => 'Subtração';

  @override
  String get solidIntersection => 'Interseção';

  @override
  String get solidPickOther => 'Clique no sólido com o qual combinar.';

  @override
  String get solidPickTool => 'Clique no sólido a subtrair.';

  @override
  String get solidSeparate => 'Separar';

  @override
  String get solidPickEdges => 'Clique primeiro nas arestas na vista.';

  @override
  String get solidRestoreEdges => 'Restaurar arestas';

  @override
  String get view3d => 'Vista 3D';

  @override
  String get backToPlan => 'Voltar à planta';

  @override
  String get viewFrom => 'Ver de';

  @override
  String get viewSouthwest => 'Isométrica sudoeste';

  @override
  String get viewSoutheast => 'Isométrica sudeste';

  @override
  String get viewNortheast => 'Isométrica nordeste';

  @override
  String get viewNorthwest => 'Isométrica noroeste';

  @override
  String get viewBottom => 'Inferior';

  @override
  String get viewBack => 'Posterior';

  @override
  String get viewLeft => 'Esquerda';

  @override
  String get styleWireframe => 'Estrutura de arame';

  @override
  String get styleHidden => 'Linhas ocultas';

  @override
  String get styleShaded => 'Sombreado';

  @override
  String get styleShadedWithEdges => 'Sombreado com arestas';

  @override
  String get importPdf => 'Importar PDF…';

  @override
  String get importPdfAsDrawing => 'Importar como desenho…';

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

    return 'Todas as $countString páginas';
  }

  @override
  String get importPdfScale => 'Escala';

  @override
  String get importPdfScaleHelp =>
      'A escala impressa na folha, para que os comprimentos fiquem no tamanho real.';

  @override
  String get importPdfScaleFound => 'Encontrada no PDF.';

  @override
  String get importPdfInto => 'Importar em';

  @override
  String get importPdfInclude => 'Incluir';

  @override
  String get importPdfText => 'Texto';

  @override
  String get importPdfFills => 'Áreas preenchidas';

  @override
  String get importPdfPictures => 'Imagens';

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
      'É uma digitalização ou imagem, por isso as linhas não podem ser editadas uma a uma.';

  @override
  String importPdfLeftOut(String items) {
    return 'Omitido: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Nada para importar foi encontrado em $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name está protegido por senha e não pode ser aberto';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Estas imagens do PDF não estão no arquivo: $files';
  }

  @override
  String get sketch => 'Esboço';

  @override
  String get sketchEdit => 'Editar esboço';

  @override
  String get sketchFinish => 'Concluir';

  @override
  String get sketchConflict =>
      'Isso não é compatível com as outras restrições e cotas.';

  @override
  String get sketchNeedless =>
      'O esboço já garante isso, então não é necessário.';

  @override
  String get sketchHintSelect =>
      'Clique em linhas e pontos para restringi-los, ou arraste-os. Shift adiciona à seleção.';

  @override
  String get sketchHintLine =>
      'Clique onde cada linha começa e termina. Esc encerra.';

  @override
  String get sketchHintRectangle => 'Clique em dois cantos opostos.';

  @override
  String get sketchHintCircle =>
      'Clique no centro e depois em um ponto do círculo.';

  @override
  String get sketchHintArc =>
      'Clique nas duas extremidades do arco e depois em um ponto dele.';

  @override
  String get sketchHintFillet =>
      'Clique em um canto entre duas linhas para arredondá-lo.';

  @override
  String get sketchHintDimension =>
      'Clique em uma linha, um círculo ou dois objetos e depois onde fica a cota.';

  @override
  String get sketchCoincident => 'Coincidente';

  @override
  String get sketchParallel => 'Paralelo';

  @override
  String get sketchCollinear => 'Colinear';

  @override
  String get sketchEqual => 'Igual';

  @override
  String get sketchSymmetric => 'Simétrico';

  @override
  String get sketchConcentric => 'Concêntrico';

  @override
  String get sketchFixed => 'Fixo';

  @override
  String get sketchConstruction => 'Construção';

  @override
  String get sketchConstraints => 'Restrições';

  @override
  String get sketchPickFirst =>
      'Selecione linhas, círculos ou pontos para restringi-los.';

  @override
  String get sketchDimensions => 'Cotas';

  @override
  String get sketchDefined => 'Totalmente definido';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ainda há $count tamanhos ou posições livres',
      one: 'Ainda há 1 tamanho ou posição livre',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Ajustar ao papel';

  @override
  String get pdfScaleHelp =>
      'Para o modelo. Os layouts mantêm a própria escala.';

  @override
  String get pdfCutOff =>
      'Nesta escala o desenho é maior que o papel, então as bordas são cortadas.';

  @override
  String get pdfArea => 'Parte do modelo';

  @override
  String get pdfAreaAll => 'Tudo';

  @override
  String get pdfAreaView => 'O que a janela mostra';

  @override
  String get workshopDrawing => 'Desenho de fabricação';

  @override
  String get workshopDrawingMenu => 'Criar desenho de fabricação…';

  @override
  String get workshopTitle => 'Título';

  @override
  String get workshopNumber => 'Número do desenho';

  @override
  String get workshopRevision => 'Revisão';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Acabamento';

  @override
  String get workshopDrawnBy => 'Desenhado por';

  @override
  String get workshopDate => 'Data';

  @override
  String get workshopHidden => 'Linhas ocultas';

  @override
  String get workshopTangent => 'Linhas de início de dobra';

  @override
  String get workshopSection => 'Vista em corte';

  @override
  String workshopSectionName(String letters) {
    return 'Corte $letters';
  }

  @override
  String get workshopIsometric => 'Isométrica';

  @override
  String get workshopBend => 'Dobra';

  @override
  String get workshopSheet => 'Folha';

  @override
  String get sketchHintTrim =>
      'Clique no trecho de uma linha, um arco ou um círculo que deseja cortar.';

  @override
  String get viewPerspective => 'Perspetiva';

  @override
  String get sketchHintNew =>
      'Desenhe um contorno fechado para uma chapa, ou a vista lateral aberta de uma peça a ser dobrada.';

  @override
  String get sheetProfile => 'Perfil';

  @override
  String get sheetEditProfile => 'Editar perfil';

  @override
  String get sheetProfileFlip => 'Chapa do outro lado da linha';

  @override
  String get sheetProfileDrives =>
      'O perfil define seu comprimento e sua dobra.';

  @override
  String get assembly => 'Montagem';

  @override
  String assemblyPart(int number) {
    return 'Peça $number';
  }

  @override
  String get assemblyNoParts => 'Este desenho não tem peças 3D.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count peças',
      many: '$count peças',
      one: '$count peça',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Selecionar';

  @override
  String get assemblyDrag => 'Arrastar';

  @override
  String get assemblyFit => 'Encaixar';

  @override
  String get assemblySelectHint =>
      'Clique nas peças para selecioná-las. Mantenha Shift pressionado para adicionar outras.';

  @override
  String get assemblyDragHint =>
      'Arraste uma peça para deslizá-la ao longo da face por onde você a pega.';

  @override
  String get assemblyFitFirst =>
      'Clique em uma face, um furo ou uma aresta da peça a mover.';

  @override
  String assemblyFitSecond(String part) {
    return 'Clique no lugar de outra peça para onde ela vai. $part será movida.';
  }

  @override
  String get assemblyRefused =>
      'Isso não é possível com os encaixes anteriores.';

  @override
  String get assemblyDistance => 'Distância entre os dois';

  @override
  String get assemblyFlip => 'Inverter';

  @override
  String get assemblyNoneSelected => 'Nenhuma peça selecionada';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count peças selecionadas',
      many: '$count peças selecionadas',
      one: '$count peça selecionada',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Mover';

  @override
  String get assemblyAngle => 'Ângulo';

  @override
  String assemblyTurn(String axis) {
    return 'Girar em torno de $axis';
  }

  @override
  String get assemblyTurned => 'Girar';

  @override
  String get assemblyCopies => 'Cópias em linha';

  @override
  String get assemblyCount => 'Número de cópias';

  @override
  String get assemblySpacing => 'Espaçamento';

  @override
  String get assemblyCopy => 'Copiar';

  @override
  String get assemblyCheck => 'Verificar';

  @override
  String get assemblyClashes => 'Verificar interferências';

  @override
  String get assemblyNoClash => 'Nenhuma peça se sobrepõe.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pares de peças se sobrepõem',
      many: '$count pares de peças se sobrepõem',
      one: '$count par de peças se sobrepõe',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count peças têm falhas na superfície, então a verificação não é certa para elas.',
      many:
          '$count peças têm falhas na superfície, então a verificação não é certa para elas.',
      one:
          '$count peça tem falhas na superfície, então a verificação não é certa para ela.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Pelo menos $depth de profundidade';
  }

  @override
  String get assemblyPartsList => 'Lista de peças';

  @override
  String get assemblyItem => 'Item';

  @override
  String get assemblyName => 'Nome';

  @override
  String get assemblyQuantity => 'Quantidade';

  @override
  String get assemblySize => 'Dimensões totais';

  @override
  String get assemblyCopyList => 'Copiar como texto';

  @override
  String get lasercutMenu => 'Criar arquivo de corte a laser…';

  @override
  String get lasercutFile => 'Arquivo de corte a laser';

  @override
  String get lasercutQuantity => 'Quantidade';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString sólidos foram deixados de fora: não são dobrados de uma única chapa.',
      one:
          '$countString sólido foi deixado de fora: não é dobrado de uma única chapa.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Não há aqui nenhuma peça de chapa para cortar. Selecione uma ou abra o desenho que contém a peça 3D.';

  @override
  String get visualStyle => 'Estilo visual';

  @override
  String get styleRealistic => 'Realista';

  @override
  String get styleConceptual => 'Conceptual';

  @override
  String get styleShadesOfGray => 'Tons de cinzento';

  @override
  String get styleXRay => 'Raios X';

  @override
  String get styleSketchy => 'Esboço';

  @override
  String get styleNeedsViewport =>
      'Selecione primeiro uma janela de visualização.';

  @override
  String get editPart => 'Editar peça';

  @override
  String get turnOffLayer => 'Desativar';

  @override
  String get sheetNewPart => 'Nova peça';

  @override
  String get sheetHistory => 'Histórico';

  @override
  String get sheetExport => 'Exportar';

  @override
  String get sheetClickEdge => 'Clique em uma aresta da peça.';

  @override
  String get sheetRename => 'Renomear';

  @override
  String get sheetRollBack => 'Voltar até aqui';

  @override
  String get sheetShowWhole => 'Mostrar a peça inteira';

  @override
  String get sheetLeaveOut => 'Suprimir';

  @override
  String get sheetPutBack => 'Reativar';

  @override
  String get sheetFeatureMenu => 'Opções';

  @override
  String get sheetOtherStep => 'Não pode ser alterado aqui';

  @override
  String get snapNextPoint => 'Snap para o próximo ponto';

  @override
  String get copyHistory => 'Copiar histórico';

  @override
  String get solidFaceAdd => 'Adicionar na face';

  @override
  String get solidFaceCut => 'Cortar da face';

  @override
  String get solidPickFace => 'Clique em uma face plana para esboçar nela.';

  @override
  String get solidFaceGone =>
      'A face em que isto foi esboçado não existe mais, por isso fica onde estava.';

  @override
  String get solidSketchHint => 'Desenhe um ou mais contornos fechados.';

  @override
  String get closeTab => 'Fechar aba';

  @override
  String get closeOtherTabs => 'Fechar as outras';

  @override
  String get closeTabsToRight => 'Fechar abas à direita';

  @override
  String get closeAllTabs => 'Fechar tudo';

  @override
  String get sortTabsByName => 'Ordenar abas por nome';

  @override
  String get viewAllTabs => 'Ver todas as abas';

  @override
  String get openTabs => 'Abas abertas';

  @override
  String get tabs => 'Abas';

  @override
  String get selectTabs => 'Selecionar abas';

  @override
  String get searchTabs => 'Pesquisar abas';

  @override
  String get clearTabSearch => 'Limpar pesquisa';

  @override
  String get noMatchingTabs => 'Nenhuma aba correspondente';

  @override
  String get closeSelectedTabs => 'Fechar selecionadas';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString abertas';
  }

  @override
  String get saveCopies => 'Salvar cópias';

  @override
  String get saveChangesTitle => 'Salvar alterações?';

  @override
  String get dontSave => 'Não salvar';

  @override
  String get saveAll => 'Salvar tudo';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documentos têm alterações não salvas.',
      one: 'Um documento tem alterações não salvas.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Mostrar na pasta';

  @override
  String get couldNotShowInFolder =>
      'Não foi possível mostrar o arquivo na pasta.';

  @override
  String get sheetAddBend => 'Adicionar dobra';

  @override
  String sheetBend(int number) {
    return 'Dobra $number';
  }

  @override
  String get sheetFromEdge => 'Distância da aresta';

  @override
  String get partFinishTip => 'Colocar a peça no desenho e voltar';

  @override
  String get partSaveFile => 'Salvar em um arquivo de peça…';

  @override
  String get dockLeft => 'Encaixar à esquerda';

  @override
  String get dockRight => 'Encaixar à direita';

  @override
  String get dockTop => 'Encaixar na parte superior';

  @override
  String get dockBottom => 'Encaixar na parte inferior';

  @override
  String get dockFloat => 'Tornar flutuante';

  @override
  String get dockCollapse => 'Recolher';

  @override
  String get dockExpand => 'Expandir';

  @override
  String get dockReset => 'Redefinir layout dos painéis';

  @override
  String get panels => 'Painéis';

  @override
  String get commandLinePanel => 'Linha de comando';

  @override
  String get solidThroughAll => 'Através de tudo';

  @override
  String get assemblyFits => 'Encaixes';

  @override
  String get assemblyRemoveFit => 'Remover encaixe';

  @override
  String get assemblyFixed => 'Fixa no lugar';

  @override
  String get photoTitle => 'Traçar uma foto';

  @override
  String get photoSheet => 'Folha de marcadores';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint => 'Imprima a folha de marcadores em tamanho real.';

  @override
  String get photoStepLay =>
      'Coloque a peça plana entre os quadrados, com luz suave de todos os lados. Sombras fortes deslocam as bordas.';

  @override
  String get photoStepTake =>
      'Tire a foto de cima, com todos os quadrados visíveis.';

  @override
  String get photoRulerAcross => 'Régua, largura';

  @override
  String get photoRulerDown => 'Régua, altura';

  @override
  String get photoRulerHelp =>
      'Impressoras raramente mantêm o tamanho. Meça as duas linhas impressas e digite o que a régua indica.';

  @override
  String get photoEdge => 'Escuridão da borda';

  @override
  String get photoRound => 'Arredondar medidas para';

  @override
  String get photoLeaveOut => 'Clique em um furo para excluí-lo.';

  @override
  String get photoMakePart => 'Criar peça de chapa';

  @override
  String get photoPlace => 'Adicionar ao desenho';

  @override
  String get photoUnreadable =>
      'Esta imagem não pode ser aberta aqui. Tente um JPEG ou PNG.';

  @override
  String get photoNoSheet =>
      'A folha de marcadores não foi encontrada. Pelo menos quatro quadrados devem estar nítidos e inteiros.';

  @override
  String get photoNotFlat =>
      'Os quadrados não se alinham. Deixe a folha plana e tire a foto de novo.';

  @override
  String get photoNoPart =>
      'Nenhuma peça foi encontrada na folha. Tente mudar a escuridão da borda.';

  @override
  String get photoCutOff =>
      'A peça cobre os quadrados. Use uma folha maior ou mova a peça para o meio.';

  @override
  String sheetCut(int number) {
    return 'Corte $number';
  }

  @override
  String get scanOpen => 'Abrir';

  @override
  String get scanUnits => 'Unidades do arquivo';

  @override
  String get scanUp => 'Para cima';

  @override
  String scanSize(String size) {
    return 'Tamanho: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pontos',
      one: '$countString ponto',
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
      other: '$countString triângulos',
      one: '$countString triângulo',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Há pontos demais, então 1 em cada $countString é mostrado.';
  }

  @override
  String get scanCompressed =>
      'Não é possível abrir digitalizações LAZ compactadas. Exporte como LAS.';

  @override
  String get scanEmpty => 'Não há pontos no arquivo.';

  @override
  String get scanUnreadable =>
      'Está danificado ou não é um tipo de digitalização que o DartCAD conhece.';

  @override
  String scanKeepBeside(String files) {
    return 'Mantenha esta digitalização na mesma pasta do desenho: $files';
  }

  @override
  String get ribbonHome => 'Início';

  @override
  String get ribbonInsert => 'Inserir';

  @override
  String get ribbonAnnotate => 'Anotar';

  @override
  String get ribbonView => 'Exibir';

  @override
  String get ribbonOutput => 'Saída';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Editor de blocos';

  @override
  String get ribbonCollapse => 'Recolher a faixa de opções';

  @override
  String get ribbonExpand => 'Expandir a faixa de opções';

  @override
  String get ribbonSelection => 'Seleção';

  @override
  String get ribbonUtilities => 'Utilitários';

  @override
  String get ribbonClipboard => 'Área de transferência';

  @override
  String get ribbonMarkup => 'Marcação';

  @override
  String get ribbonCombine => 'Combinar';

  @override
  String get ribbonEdges => 'Arestas';

  @override
  String get ribbonNavigate => 'Navegar';

  @override
  String get ribbonViews2d => 'Vistas 2D';

  @override
  String get ribbonViewports => 'Janelas de visualização';

  @override
  String get toolPolarArray => 'Matriz polar';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Alinhada';

  @override
  String get toolDimOrdinate => 'Ordenada';

  @override
  String get toolDimContinue => 'Contínua';

  @override
  String get toolDimBaseline => 'Linha de base';

  @override
  String get toolLayerIsolate => 'Isolar camadas';

  @override
  String get toolLayerRestore => 'Restaurar camadas';

  @override
  String get toolLayerOff => 'Desativar camadas';

  @override
  String get toolCopyClip => 'Copiar para a área de transferência';

  @override
  String get toolList => 'Lista';

  @override
  String get toolCoordinates => 'Coordenadas';

  @override
  String get toolCalculator => 'Calculadora';

  @override
  String get toolFind => 'Localizar';

  @override
  String get toolNewLayout => 'Novo layout';

  @override
  String get toolModelSpace => 'Modelo na janela';

  @override
  String get toolFilletEdge => 'Arredondar aresta';

  @override
  String get toolChamferEdge => 'Chanfrar aresta';

  @override
  String get ribbonBends => 'Dobras';

  @override
  String get ribbonCutouts => 'Furos e estampos';

  @override
  String get ribbonCustomize => 'Personalizar a faixa de opções';

  @override
  String get ribbonCustomizeHint =>
      'Arraste ferramentas e seções para onde quiser ou clique duas vezes em uma ferramenta para adicioná-la.';

  @override
  String get ribbonFindTool => 'Localizar uma ferramenta';

  @override
  String get ribbonAdd => 'Adicionar à faixa de opções';

  @override
  String get ribbonRemove => 'Remover da faixa de opções';

  @override
  String get ribbonLarge => 'Botão grande';

  @override
  String get ribbonMoveUp => 'Mover para cima';

  @override
  String get ribbonMoveDown => 'Mover para baixo';

  @override
  String get ribbonNewTab => 'Nova guia';

  @override
  String get ribbonNewGroup => 'Nova seção';

  @override
  String get ribbonShowTab => 'Mostrar esta guia';

  @override
  String get ribbonHideTab => 'Ocultar esta guia';

  @override
  String get ribbonReset => 'Restaurar o padrão';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get sheetAddBead => 'Nervura';

  @override
  String sheetBead(int number) {
    return 'Nervura $number';
  }

  @override
  String get sheetSection => 'Seção transversal';

  @override
  String get sheetSectionRound => 'Redonda';

  @override
  String get sheetSectionFlat => 'Fundo plano';

  @override
  String get sheetSectionV => 'Em V';

  @override
  String get moveToNewWindow => 'Mover para uma nova janela';

  @override
  String get newWindow => 'Nova janela';

  @override
  String get newView => 'Nova vista deste desenho';

  @override
  String partEditing(String name) {
    return 'Editando $name';
  }

  @override
  String get paperTitle => 'Traçar um desenho';

  @override
  String get paperStepTake =>
      'Abra uma digitalização, ou uma foto tirada de cima com os quatro cantos do papel.';

  @override
  String get paperStepSize =>
      'Escolha o tamanho do papel ou digite o comprimento real de uma linha.';

  @override
  String get paperOther => 'Outro';

  @override
  String get paperCorners => 'Mover cantos';

  @override
  String get paperUseCorners => 'Usar estes cantos';

  @override
  String get paperCornersHelp =>
      'Arraste cada alça para perto de um canto do papel. Depois ela se ajusta à borda.';

  @override
  String get paperSmooth => 'Suavizar linhas trêmulas';

  @override
  String get paperLetters => 'Manter letras';

  @override
  String get paperLength => 'Comprimento';

  @override
  String get paperDiameter => 'Diâmetro';

  @override
  String get paperRadius => 'Raio';

  @override
  String get paperSizeHelp =>
      'Clique em uma linha e digite o comprimento real para definir a escala.';

  @override
  String get paperNoLines =>
      'Nenhuma linha foi encontrada. Tente mudar a escuridão da borda.';

  @override
  String get sheetAddStiffener => 'Reforço';

  @override
  String sheetStiffener(int number) {
    return 'Reforço $number';
  }

  @override
  String get sheetAlongBend => 'Distância ao longo da dobra';

  @override
  String get sheetStiffenerLength => 'Comprimento de cada lado';

  @override
  String get ribbonModify3d => 'Modificar em 3D';

  @override
  String get ribbonRotateAxis => 'Rotacionar em torno de reta';

  @override
  String get namedSizes => 'Medidas com nome';

  @override
  String get namedSizesHint =>
      'Uma medida pode ser um número, um nome ou uma fórmula, como width / 2 - 1.5. Altere-a aqui e tudo o que a usa acompanha.';

  @override
  String get namedSizesFormula => 'Medida ou fórmula';

  @override
  String get namedSizesValue => 'Valor';

  @override
  String get sheetBendRule => 'Planificar por';

  @override
  String get sheetOtherBends => 'Outras dobras';

  @override
  String sheetEditBendTable(int count) {
    return 'Editar tabela de dobras ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Dobras fora da tabela: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Dobras medidas para cada espessura, raio interno e ângulo. Os raios e ângulos intermediários são calculados.';

  @override
  String get importCsv => 'Importar CSV…';

  @override
  String get exportCsv => 'Exportar CSV…';

  @override
  String get sheetBendTableColumns =>
      'A primeira linha deve nomear as colunas: Thickness, Radius, Angle e K-factor, Allowance ou Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'A linha $line não é uma dobra.';
  }

  @override
  String get history3d => 'Peças e histórico';

  @override
  String get historyFilterHint => 'Filtrar peças e etapas';

  @override
  String get historyNone => 'Este desenho não tem peças 3D.';

  @override
  String get historyNoMatch => 'Nenhuma peça ou etapa corresponde.';

  @override
  String get historyEditPart => 'Editar peça';

  @override
  String get historyHide => 'Ocultar';

  @override
  String get historyShow => 'Mostrar';

  @override
  String get scanAdd => 'Adicionar digitalização 3D';

  @override
  String get scanFileType => 'Digitalizações 3D';

  @override
  String get ribbonScans => 'Digitalizações 3D';

  @override
  String get agents => 'Agentes de IA (MCP)';

  @override
  String get agentsAllow =>
      'Permitir que agentes neste computador usem o DartCAD';

  @override
  String get agentsAbout =>
      'Só podem se conectar programas deste computador que tenham a chave. O DartCAD pergunta a você antes que um agente substitua um arquivo.';

  @override
  String get agentsConnect =>
      'Para conectar o Claude Code, execute isto uma vez em um terminal:';

  @override
  String get agentsCopy => 'Copiar comando';

  @override
  String get agentsNewKey => 'Nova chave';

  @override
  String agentsFailed(String error) {
    return 'Os agentes não conseguem se conectar: $error';
  }

  @override
  String get agentsReplaceTitle =>
      'Permitir que o agente substitua este arquivo?';

  @override
  String agentsReplaceBody(String path) {
    return 'Um agente quer salvar por cima de $path. O conteúdo atual do arquivo seria perdido.';
  }

  @override
  String get viewportOtherView => 'Outra vista';

  @override
  String get viewportCurrentView => 'Vista 3D atual';

  @override
  String get viewportsFilter => 'Localizar uma janela de visualização';

  @override
  String get viewportsNone =>
      'Este layout ainda não tem janelas de visualização.';

  @override
  String get viewportsNoMatch => 'Nenhuma janela de visualização corresponde.';

  @override
  String get viewportsOnLayout =>
      'Abra um layout para ver suas janelas de visualização.';

  @override
  String get viewportShowAll => 'Mostrar todo o modelo';

  @override
  String get viewportWorkInside => 'Trabalhar dentro';

  @override
  String get solidSlant => 'Inclinação';

  @override
  String get solidSlantDirection => 'Direção da inclinação';

  @override
  String get solidSmooth => 'Lados suaves';

  @override
  String get solidSquareStart => 'Perpendicular em baixo';

  @override
  String get solidSquareEnd => 'Perpendicular em cima';

  @override
  String get stepAdd => 'Adicionar um arquivo STEP/IGES/SAT';

  @override
  String get stepFileType => 'Arquivos STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Já existe um bloco com esse nome.';

  @override
  String get blocksFilter => 'Localizar um bloco';

  @override
  String get blocksNoMatch => 'Nenhum bloco corresponde.';

  @override
  String get blockOptions => 'Opções do bloco';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Colocado $count vezes no desenho',
      one: 'Colocado $count vez no desenho',
      zero: 'Não usado no desenho',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Ângulo por dobra nos arcos (°)';

  @override
  String get sheetShellSeam => 'Direção da junta (°)';

  @override
  String get sheetShellOutside => 'Os contornos são o lado externo';

  @override
  String get linksTitle => 'Referências externas';

  @override
  String get linksReload => 'Recarregar tudo';

  @override
  String get linkOpen => 'Abrir arquivo';

  @override
  String get linkFind => 'Localizar arquivo…';

  @override
  String get linkBind => 'Incorporar a este desenho';

  @override
  String get linkChanged => 'O arquivo mudou';

  @override
  String get linkMissing => 'Arquivo não encontrado';

  @override
  String get linkOutside =>
      'Em uma pasta ainda não aberta: use Localizar arquivo';

  @override
  String get linkUnreadable => 'Não é possível ler o arquivo';

  @override
  String linksChanged(String names) {
    return 'Arquivos alterados: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Recarregado: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Arquivos referenciados não carregados: $names';
  }

  @override
  String get linksShow => 'Mostrar';

  @override
  String get linkSelf => 'Um desenho não pode mostrar a si mesmo.';

  @override
  String get chamferBy => 'Tamanho por';

  @override
  String get chamferEqual => 'Distâncias iguais';

  @override
  String get chamferTwo => 'Duas distâncias';

  @override
  String get chamferAngle => 'Distância e ângulo';

  @override
  String get chamferSwap => 'Trocar lados';

  @override
  String get chamferSecond => 'Segunda distância';

  @override
  String get toolThread => 'Rosca';

  @override
  String get threadSize => 'Tamanho da rosca';

  @override
  String get threadPitch => 'Passo';

  @override
  String get threadWhole => 'Todo o comprimento';

  @override
  String get threadRemove => 'Remover rosca';

  @override
  String get devTools => 'Ferramentas do desenvolvedor';

  @override
  String sheetBody(int number) {
    return 'Sólido unido $number';
  }

  @override
  String get threadNone => 'Nenhuma';

  @override
  String get solidPulled => 'Face puxada';

  @override
  String get solidPushed => 'Face empurrada';

  @override
  String get cutViewOff => 'Parar de cortar';

  @override
  String get shellRemove => 'Preencher de novo';

  @override
  String get propDensity => 'Densidade (g/cm³)';

  @override
  String get propWeight => 'Peso (kg)';

  @override
  String get crashTitle => 'O DartCAD falhou da última vez';

  @override
  String get crashQuestion =>
      'Enviar este relatório para ajudar a corrigir o problema? Só estas informações serão enviadas.';

  @override
  String get crashSend => 'Enviar';

  @override
  String get crashDecline => 'Não enviar';

  @override
  String get crashSent => 'Relatório de falha enviado';

  @override
  String get crashFailure =>
      'Não foi possível enviar o relatório. Verifique sua conexão e tente de novo.';

  @override
  String get privacyPolicy => 'Política de privacidade';

  @override
  String get crashWebTitle => 'Ocorreu um erro no DartCAD da última vez';

  @override
  String get saveAsDwg => 'Salvar como DWG…';

  @override
  String get dwgCheckFile =>
      'Salvar como DWG é um recurso novo. Confira a cópia no programa CAD de destino antes de usá-la.';

  @override
  String get dwgInUse => 'Este arquivo está aberto';

  @override
  String get dwgChooseAnother => 'Escolher outro nome';

  @override
  String get dwgTransparency => 'Objetos e camadas que perdem a transparência';

  @override
  String get dwgClip => 'Limites de recorte';

  @override
  String get dwgLinks => 'Vínculos entre objetos';

  @override
  String get dwgPartEdits =>
      'A cópia não incluirá todas as alterações da peça.';

  @override
  String get dwgOtherData =>
      'Dados salvos por outros programas que o DartCAD não mostra';

  @override
  String get dwgCopyTitle => 'Salvar uma cópia DWG?';

  @override
  String get dwgNearestColor =>
      'Cores alteradas para a mais próxima entre as 255 cores padrão';

  @override
  String get dwgRenamed => 'Itens renomeados';

  @override
  String get dwgViewportLayers =>
      'Configurações de camada da janela de visualização';

  @override
  String get dwgSolidEdges => 'Sólidos 3D dos quais só as arestas são salvas';

  @override
  String get dwgSolidFaces => 'Faces de sólidos 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Não foi possível verificar estes caminhos de referência na cópia\n$names';
  }
}
