// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class DartCadViewerLocalizationsPt extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get create => 'Criar';

  @override
  String get clear => 'Limpar';

  @override
  String get layersTitle => 'Camadas';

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
  String get newLayer => 'Nova camada';

  @override
  String get layersShowAll => 'Todas';

  @override
  String get layersShowNone => 'Nenhuma';

  @override
  String get layersFilterHint => 'Filtrar camadas';

  @override
  String get noLayers => 'Nenhuma camada';

  @override
  String get noLayersMatch => 'Nenhuma camada corresponde';

  @override
  String get layerNameLabel => 'Nome';

  @override
  String get layerNameEmpty => 'Digite um nome';

  @override
  String get layerNameTaken => 'Já existe uma camada com esse nome';

  @override
  String get currentLayerTooltip => 'Camada atual: novos objetos vão para ela';

  @override
  String get lockedLayerTooltip => 'Bloqueada: não pode ser selecionada';

  @override
  String get showOnlyThisLayer => 'Mostrar só esta camada';

  @override
  String get makeLayerCurrent => 'Definir como atual';

  @override
  String get lockLayer => 'Bloquear';

  @override
  String get unlockLayer => 'Desbloquear';

  @override
  String get layerColor => 'Cor';

  @override
  String get layerOptions => 'Opções da camada';

  @override
  String get undoLayerColor => 'Cor da camada';

  @override
  String get undoLockLayer => 'Bloquear camada';

  @override
  String get undoUnlockLayer => 'Desbloquear camada';

  @override
  String get freezeLayer => 'Congelar';

  @override
  String get thawLayer => 'Descongelar';

  @override
  String get renameLayer => 'Renomear';

  @override
  String get deleteLayer => 'Excluir';

  @override
  String get deleteLayerBlocked =>
      'A camada 0, a camada atual e as camadas em uso não podem ser excluídas';

  @override
  String get frozenLayerTooltip =>
      'Congelada: oculta, com os blocos posicionados nela';

  @override
  String get undoFreezeLayer => 'Congelar camada';

  @override
  String get undoThawLayer => 'Descongelar camada';

  @override
  String get undoRenameLayer => 'Renomear camada';

  @override
  String get undoDeleteLayer => 'Excluir camada';

  @override
  String get undoLayerVisibility => 'Visibilidade das camadas';

  @override
  String get colorByLayer => 'PorCamada';

  @override
  String get colorByBlock => 'PorBloco';

  @override
  String get colorRed => 'Vermelho';

  @override
  String get colorYellow => 'Amarelo';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorCyan => 'Ciano';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Branco';

  @override
  String get colorGray => 'Cinza';

  @override
  String get colorLightGray => 'Cinza-claro';

  @override
  String get linetypeContinuous => 'Contínua';

  @override
  String get lineweightDefault => 'Padrão';

  @override
  String get modelSpace => 'Modelo';

  @override
  String blockSpace(String name) {
    return 'Bloco: $name';
  }

  @override
  String get formatUnknown => 'Desconhecido';

  @override
  String get osnapEndpoint => 'Ponto final';

  @override
  String get osnapMidpoint => 'Ponto médio';

  @override
  String get osnapCenter => 'Centro';

  @override
  String get osnapQuadrant => 'Quadrante';

  @override
  String get osnapNode => 'Nó';

  @override
  String get osnapInsertion => 'Inserção';

  @override
  String get osnapIntersection => 'Interseção';

  @override
  String get osnapPerpendicular => 'Perpendicular';

  @override
  String get osnapNearest => 'Mais próximo';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Linha';

  @override
  String get entityPoint => 'Ponto';

  @override
  String get entityCircle => 'Círculo';

  @override
  String get entityArc => 'Arco';

  @override
  String get entityEllipse => 'Elipse';

  @override
  String get entityPolyline => 'Polilinha';

  @override
  String get entity3dPolyline => 'Polilinha 3D';

  @override
  String get entitySolid => 'Sólido';

  @override
  String get entity3dFace => 'Face 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Texto';

  @override
  String get entityMText => 'Texto multilinha';

  @override
  String get entityDimension => 'Cota';

  @override
  String get entityBlockReference => 'Referência de bloco';

  @override
  String get entityViewport => 'Janela de visualização';

  @override
  String get entityHatch => 'Hachura';

  @override
  String get entityLeader => 'Chamada';

  @override
  String get entityImage => 'Imagem';

  @override
  String get entityWipeout => 'Máscara';

  @override
  String get entityMultiline => 'Multilinha';

  @override
  String get entityConstructionLine => 'Linha de construção';

  @override
  String get entityRay => 'Semirreta';

  @override
  String get entityTolerance => 'Tolerância';

  @override
  String get entityAttributeDefinition => 'Definição de atributo';

  @override
  String get commandLine => 'Linha';

  @override
  String get commandPolyline => 'Polilinha';

  @override
  String get commandCircle => 'Círculo';

  @override
  String get commandArc => 'Arco';

  @override
  String get commandRectangle => 'Retângulo';

  @override
  String get commandText => 'Texto';

  @override
  String get commandAttribute => 'Atributo';

  @override
  String get commandBlock => 'Bloco';

  @override
  String get commandInsert => 'Inserir bloco';

  @override
  String get commandEditBlock => 'Editar bloco';

  @override
  String get commandUpdateAttributes => 'Atualizar atributos';

  @override
  String get commandPoint => 'Ponto';

  @override
  String get commandPolygon => 'Polígono';

  @override
  String get commandDimension => 'Cota';

  @override
  String get commandHatch => 'Hachura';

  @override
  String get commandMove => 'Mover';

  @override
  String get commandCut => 'Recortar';

  @override
  String get commandCopyBase => 'Copiar com ponto base';

  @override
  String get commandPaste => 'Colar';

  @override
  String get commandPasteOriginal => 'Colar nas coordenadas originais';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'Nada foi copiado';

  @override
  String get helpCopyclip => 'Copia objetos para a área de transferência';

  @override
  String get helpCutclip => 'Move objetos para a área de transferência';

  @override
  String get helpCopybase =>
      'Copia objetos para a área de transferência com um ponto base';

  @override
  String get helpPasteclip => 'Cola o que foi copiado no ponteiro';

  @override
  String get helpPasteorig => 'Cola o que foi copiado onde estava';

  @override
  String get commandCopy => 'Copiar';

  @override
  String get commandRotate => 'Rotacionar';

  @override
  String get commandScale => 'Escala';

  @override
  String get commandMirror => 'Espelhar';

  @override
  String get commandOffset => 'Deslocamento';

  @override
  String get commandStretch => 'Esticar';

  @override
  String get commandTrim => 'Aparar';

  @override
  String get commandExtend => 'Estender';

  @override
  String get commandFillet => 'Concordância';

  @override
  String get commandChamfer => 'Chanfro';

  @override
  String get commandBreak => 'Quebra';

  @override
  String get commandArray => 'Matriz';

  @override
  String get commandJoin => 'Unir';

  @override
  String get commandExplode => 'Explodir';

  @override
  String get commandMatchProperties => 'Corresponder propriedades';

  @override
  String get commandErase => 'Apagar';

  @override
  String get helpLine => 'Desenha segmentos de linha';

  @override
  String get helpPline => 'Desenha uma polilinha';

  @override
  String get helpCircle => 'Círculo por centro e raio';

  @override
  String get helpArc => 'Arco por três pontos';

  @override
  String get helpRectang => 'Retângulo por dois cantos';

  @override
  String get helpEllipse => 'Elipse pelos seus eixos';

  @override
  String get helpPolygon => 'Polígono regular por centro ou aresta';

  @override
  String get helpText => 'Texto de uma linha';

  @override
  String get helpMtext => 'Texto em várias linhas, ajustado a uma caixa';

  @override
  String get helpPoint => 'Ponto';

  @override
  String get helpAttdef =>
      'Texto com um valor próprio em cada referência de um bloco';

  @override
  String get helpBlock =>
      'Criar um bloco com objetos, para inserir quantas vezes quiser';

  @override
  String get helpInsert => 'Inserir um bloco';

  @override
  String get helpBedit => 'Alterar um bloco em todos os lugares onde está';

  @override
  String get helpBclose => 'Sair do bloco em edição';

  @override
  String get helpAttsync =>
      'Dar aos blocos inseridos os atributos atuais do seu bloco';

  @override
  String get helpDimlinear => 'Cota horizontal ou vertical';

  @override
  String get helpDimaligned => 'Cota alinhada a dois pontos';

  @override
  String get helpHatch => 'Preencher uma área ou objetos fechados';

  @override
  String get helpStretch =>
      'Estica os pontos dentro de uma janela de cruzamento';

  @override
  String get helpMatchprop => 'Copia as propriedades de um objeto para outros';

  @override
  String get helpJoin => 'Une linhas, arcos e polilinhas conectados';

  @override
  String get helpMove => 'Move objetos';

  @override
  String get helpCopy => 'Copia objetos';

  @override
  String get helpRotate => 'Rotaciona objetos';

  @override
  String get helpScale => 'Altera a escala de objetos';

  @override
  String get helpMirror => 'Espelha objetos';

  @override
  String get helpOffset => 'Desloca linhas, círculos, arcos e polilinhas';

  @override
  String get helpTrim => 'Apara objetos em suas interseções';

  @override
  String get helpExtend =>
      'Estende linhas, arcos e polilinhas até o limite mais próximo';

  @override
  String get helpFillet =>
      'Arredonda ou faz em canto vivo o canto entre linhas, arcos, círculos ou segmentos de polilinha';

  @override
  String get helpChamfer => 'Chanfra o canto entre duas linhas';

  @override
  String get helpBreak => 'Remove parte de um objeto ou o divide';

  @override
  String get helpExplode => 'Divide blocos e polilinhas em suas partes';

  @override
  String get helpArray => 'Copia objetos em linhas e colunas';

  @override
  String get helpArraypolar => 'Copia objetos em torno de um centro';

  @override
  String get helpErase => 'Apaga objetos';

  @override
  String get helpUndo => 'Desfaz a última alteração';

  @override
  String get helpRedo => 'Refaz';

  @override
  String get helpZoom => 'Zoom extensão ou janela';

  @override
  String get helpDist => 'Mede uma distância';

  @override
  String get promptFirstPoint => 'Especifique o primeiro ponto';

  @override
  String get promptNextPoint => 'Especifique o próximo ponto';

  @override
  String get promptStartPoint => 'Especifique o ponto inicial';

  @override
  String get promptCenterPoint => 'Especifique o ponto central';

  @override
  String get promptRadius =>
      'Especifique o raio (digite um valor ou selecione um ponto)';

  @override
  String get promptArcStart => 'Especifique o ponto inicial do arco';

  @override
  String get promptArcSecond => 'Especifique o segundo ponto do arco';

  @override
  String get promptArcEnd => 'Especifique o ponto final do arco';

  @override
  String get promptFirstCorner => 'Especifique o primeiro canto';

  @override
  String get promptOtherCorner =>
      'Especifique o outro canto (ou @largura,altura)';

  @override
  String get promptEllipseAxisStart => 'Especifique a extremidade do eixo';

  @override
  String get promptEllipseAxisEnd => 'Especifique a outra extremidade do eixo';

  @override
  String get promptEllipseCenter => 'Especifique o centro da elipse';

  @override
  String get promptEllipseOther => 'Especifique a distância até o outro eixo';

  @override
  String promptPolygonSides(String count) {
    return 'Digite o número de lados <$count>';
  }

  @override
  String get promptPolygonCenter => 'Especifique o centro do polígono';

  @override
  String get promptPolygonFit =>
      'Inscrito no círculo ou circunscrito a ele? <Inscrito>';

  @override
  String get promptPolygonEdgeStart =>
      'Especifique a primeira extremidade da aresta';

  @override
  String get promptPolygonEdgeEnd =>
      'Especifique a segunda extremidade da aresta';

  @override
  String get promptPoint => 'Especifique um ponto';

  @override
  String get promptTextStart => 'Especifique o ponto inicial do texto';

  @override
  String promptTextHeight(String height) {
    return 'Especifique a altura <$height>';
  }

  @override
  String get promptTextRotation =>
      'Especifique o ângulo de rotação do texto <0>';

  @override
  String promptTextStyle(String name) {
    return 'Digite o nome do estilo de texto <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Não há estilo de texto chamado $name';
  }

  @override
  String get promptEnterText => 'Digite o texto';

  @override
  String get promptAttributeTag =>
      'Digite a etiqueta do atributo (o nome, sem espaços)';

  @override
  String get promptAttributeQuestion =>
      'Digite a pergunta a fazer ao inserir o bloco, ou pressione Enter para nenhuma';

  @override
  String get promptAttributeDefault =>
      'Digite o valor padrão, ou pressione Enter para nenhum';

  @override
  String get promptBlockName => 'Digite um nome para o bloco';

  @override
  String promptRedefineBlock(String name) {
    return 'O bloco \"$name\" já existe. Substituí-lo em todo o desenho? <Não>';
  }

  @override
  String get promptInsertName => 'Digite o nome do bloco a inserir';

  @override
  String get promptEditBlock => 'Digite o nome do bloco a editar';

  @override
  String get promptSyncBlock =>
      'Digite o nome do bloco cujas referências devem ser atualizadas';

  @override
  String get promptInsertionPoint => 'Especifique o ponto de inserção';

  @override
  String get promptMtextCorner =>
      'Especifique o canto oposto (ou digite uma largura)';

  @override
  String get promptMtextNext => 'Digite a próxima linha (Enter para concluir)';

  @override
  String get promptSelectObjects => 'Selecione objetos';

  @override
  String get promptBasePoint => 'Especifique o ponto base';

  @override
  String get promptSecondPoint => 'Especifique o segundo ponto';

  @override
  String get promptSecondPointOrEnter =>
      'Especifique o segundo ponto (Enter para concluir)';

  @override
  String get promptRotationAngle => 'Especifique o ângulo de rotação';

  @override
  String get promptScaleFactor => 'Especifique o fator de escala';

  @override
  String get promptMirrorFirst =>
      'Especifique o primeiro ponto da linha de espelho';

  @override
  String get promptMirrorSecond =>
      'Especifique o segundo ponto da linha de espelho';

  @override
  String get promptEraseSource => 'Apagar objetos de origem? <Não>';

  @override
  String get promptOffsetDistance => 'Especifique a distância de deslocamento';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Especifique a distância de deslocamento <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Selecione o objeto a deslocar (Enter para concluir)';

  @override
  String get promptOffsetSide => 'Especifique um ponto no lado a deslocar';

  @override
  String get promptTrimSelect =>
      'Selecione o objeto a aparar (Enter para concluir)';

  @override
  String get promptExtendSelect =>
      'Selecione o objeto a estender (Enter para concluir)';

  @override
  String promptFilletRadius(String radius) {
    return 'Especifique o raio de concordância <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Selecione o primeiro objeto (raio $radius)';
  }

  @override
  String get promptFilletSecond => 'Selecione o segundo objeto';

  @override
  String get promptChamferSecond => 'Selecione a segunda linha';

  @override
  String promptChamferDistance1(String distance) {
    return 'Especifique a primeira distância do chanfro <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Especifique a segunda distância do chanfro <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Selecione a primeira linha (distâncias $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Selecione o objeto a quebrar';

  @override
  String get promptBreakFirst => 'Especifique o primeiro ponto de quebra';

  @override
  String get promptBreakSecond =>
      'Especifique o segundo ponto de quebra (@ divide sem espaço)';

  @override
  String get promptArrayRows => 'Digite o número de linhas <1>';

  @override
  String get promptArrayColumns => 'Digite o número de colunas <4>';

  @override
  String get promptArrayRowGap => 'Especifique a distância entre linhas';

  @override
  String get promptArrayColumnGap => 'Especifique a distância entre colunas';

  @override
  String get promptPolarCenter => 'Especifique o ponto central da matriz';

  @override
  String get promptPolarCount => 'Digite o número de itens <6>';

  @override
  String get promptPolarAngle => 'Especifique o ângulo a preencher <360>';

  @override
  String get promptDimFirst =>
      'Especifique a origem da primeira linha de extensão';

  @override
  String get promptDimSecond =>
      'Especifique a origem da segunda linha de extensão';

  @override
  String get promptDimLocation => 'Especifique a posição da linha de cota';

  @override
  String promptHatchPick(String pattern) {
    return 'Clique dentro de uma área para hachurar ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Selecione contornos fechados, Enter para hachurar ($pattern)';
  }

  @override
  String get promptStretchFirst =>
      'Especifique o primeiro canto da janela de cruzamento';

  @override
  String get promptStretchOpposite => 'Especifique o canto oposto';

  @override
  String get promptMatchSource => 'Selecione o objeto de origem';

  @override
  String get promptMatchDestination =>
      'Selecione o(s) objeto(s) de destino (Enter para concluir)';

  @override
  String get keywordClose => 'Fechar';

  @override
  String get keywordUndo => 'Desfazer';

  @override
  String get keywordYes => 'Sim';

  @override
  String get keywordNo => 'Não';

  @override
  String get keywordRadius => 'Raio';

  @override
  String get keywordCenter => 'Centro';

  @override
  String get keywordEdge => 'Aresta';

  @override
  String get keywordInscribed => 'Inscrito';

  @override
  String get keywordCircumscribed => 'Circunscrito';

  @override
  String get keywordHeight => 'Altura';

  @override
  String get keywordDistance => 'Distância';

  @override
  String get keywordFirst => 'Primeiro ponto';

  @override
  String get keywordSolid => 'Sólido';

  @override
  String get keywordLines => 'Linhas';

  @override
  String get keywordCross => 'Cruzado';

  @override
  String get noteOffsetNothing => 'Nada resta do objeto a essa distância.';

  @override
  String get noteNoBoundary => 'Nenhum limite nessa direção.';

  @override
  String get noteNoCuttingEdge => 'O objeto não cruza nenhuma aresta de corte.';

  @override
  String get noteFilletUnsupported =>
      'FILLET funciona com linhas, arcos, círculos e polilinhas 2D.';

  @override
  String get noteFilletFailed => 'Uma concordância com esse raio não cabe ali.';

  @override
  String get noteChamferFailed =>
      'As linhas são paralelas ou curtas demais para essas distâncias.';

  @override
  String get noteBreakUnsupported =>
      'BREAK funciona com linhas, arcos, círculos, elipses e polilinhas.';

  @override
  String get noteBreakFailed => 'Nada a quebrar entre esses pontos.';

  @override
  String get noteNothingExplodes => 'Nada na seleção pode ser explodido.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objetos não puderam ser explodidos.',
      one: '1 objeto não pôde ser explodido.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Os objetos selecionados não cercam uma área fechada.';

  @override
  String get noteHatchNoArea => 'Nenhuma área fechada ao redor desse ponto.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'O contorno tem $countString aberturas, a maior de $size em $point.',
      one: 'O contorno tem $countString abertura, de $size em $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nada na seleção se conecta pelas extremidades.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objetos unidos em uma polilinha.',
      one: '1 objeto unido em uma polilinha.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Esse nome não pode ser usado para um bloco.';

  @override
  String noteBlockInItself(String name) {
    return 'O bloco \"$name\" não pode conter a si mesmo.';
  }

  @override
  String get noteNoBlocks => 'Este desenho não tem blocos. Crie um com BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Não há um bloco \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString referências de bloco atualizadas.',
      one: '1 referência de bloco atualizada.',
      zero: 'Nada a atualizar.',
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
    return 'Desfeito: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Comando desconhecido \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Entrada inválida \"$input\".';
  }

  @override
  String get undoEdit => 'Edição';

  @override
  String get undoAdd => 'Adicionar';

  @override
  String get undoProperties => 'Propriedades';

  @override
  String get undoGripEdit => 'Edição por alça';

  @override
  String get promptAreaObject => 'Selecione um objeto fechado';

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
      'Esse objeto não está fechado, por isso não tem área.';

  @override
  String get helpArea => 'Mede uma área e seu perímetro';

  @override
  String get helpFind => 'Localiza texto no desenho';

  @override
  String get findHint => 'Localizar texto';

  @override
  String get findNoMatches => 'Nenhum resultado';

  @override
  String get findPrevious => 'Resultado anterior (Shift+Enter)';

  @override
  String get findNext => 'Próximo resultado (Enter)';

  @override
  String get findClose => 'Fechar (Esc)';

  @override
  String get keywordAngle => 'Ângulo';

  @override
  String get keywordDiameter => 'Diâmetro';

  @override
  String get keywordDirection => 'Direção';

  @override
  String get keywordHalfwidth => 'Meia largura';

  @override
  String get keywordLength => 'Comprimento';

  @override
  String get keywordPoints => 'Pontos';

  @override
  String get keywordReference => 'Referência';

  @override
  String get keywordSecond => 'Segundo ponto';

  @override
  String get keywordWidth => 'Largura';

  @override
  String get promptCircleFirst => 'Especifique o primeiro ponto no círculo';

  @override
  String get promptCircleSecond => 'Especifique o segundo ponto no círculo';

  @override
  String get promptCircleThird => 'Especifique o terceiro ponto no círculo';

  @override
  String get promptDiameter =>
      'Especifique o diâmetro (digite um valor ou selecione um ponto)';

  @override
  String get promptDiameterFirst =>
      'Especifique a primeira extremidade do diâmetro';

  @override
  String get promptDiameterSecond =>
      'Especifique a segunda extremidade do diâmetro';

  @override
  String promptWidthStart(String width) {
    return 'Especifique a largura inicial <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Especifique a largura final <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Especifique a meia largura inicial <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Especifique a meia largura final <$width>';
  }

  @override
  String get promptSegmentLength => 'Especifique o comprimento do segmento';

  @override
  String get promptArcAngle => 'Especifique o ângulo incluído';

  @override
  String get promptArcRadius => 'Especifique o raio do arco';

  @override
  String get promptArcDirection => 'Especifique a direção inicial do arco';

  @override
  String get promptChordLength => 'Especifique o comprimento da corda';

  @override
  String get promptChordDirection => 'Especifique a direção da corda';

  @override
  String get promptReferenceAngle => 'Especifique o ângulo de referência <0>';

  @override
  String get promptReferenceLength =>
      'Especifique o comprimento de referência <1>';

  @override
  String get promptNewAngle => 'Especifique o novo ângulo';

  @override
  String get promptNewLength => 'Especifique o novo comprimento';

  @override
  String notePolylineWidth(String width) {
    return 'A largura de linha atual é $width';
  }

  @override
  String get keywordAll => 'Tudo';

  @override
  String get keywordLast => 'Último';

  @override
  String get keywordPrevious => 'Anterior';

  @override
  String get keywordExtents => 'Extensão';

  @override
  String get promptZoom => 'Arraste uma caixa ou digite uma escala, como 2x';

  @override
  String get keywordFence => 'Cerca';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Sair';

  @override
  String get promptStretchPoint => 'Especifique o ponto de esticamento';

  @override
  String get promptRemoveObjects => 'Selecione objetos a remover da seleção';

  @override
  String get commandLengthen => 'Alongar';

  @override
  String get commandDivide => 'Dividir';

  @override
  String get commandMeasure => 'Medir';

  @override
  String get commandAlign => 'Alinhar';

  @override
  String get helpLengthen =>
      'Alterar o comprimento de linhas, arcos e polilinhas';

  @override
  String get helpDivide => 'Colocar pontos entre partes iguais de um objeto';

  @override
  String get helpMeasure =>
      'Colocar pontos a distâncias iguais ao longo de um objeto';

  @override
  String get helpAlign => 'Mover e girar objetos para alinhá-los a pontos';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dinâmico';

  @override
  String get keywordPercent => 'Porcentagem';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Escolha como alterar o comprimento ou selecione um objeto para vê-lo';

  @override
  String get promptLengthenSelect =>
      'Selecione o objeto a alterar (Enter para concluir)';

  @override
  String get promptLengthenEnd => 'Especifique a nova extremidade';

  @override
  String get promptLengthenDelta => 'Digite a variação de comprimento';

  @override
  String get promptLengthenDeltaAngle => 'Digite a variação de ângulo';

  @override
  String get promptLengthenPercent =>
      'Digite a porcentagem do comprimento atual';

  @override
  String get promptLengthenTotal => 'Digite o comprimento total';

  @override
  String get promptLengthenTotalAngle => 'Digite o ângulo total';

  @override
  String noteLength(String length) {
    return 'Comprimento $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Comprimento $length, ângulo incluído $angle';
  }

  @override
  String get noteLengthenFailed => 'O objeto não pode ter esse comprimento';

  @override
  String get noteLengthenUnsupported =>
      'Só é possível alongar linhas, arcos e polilinhas abertas';

  @override
  String get noteLengthenArcsOnly => 'Só é possível alongar arcos por ângulo';

  @override
  String get promptDivideSelect => 'Selecione o objeto a dividir';

  @override
  String get promptDivideCount => 'Digite o número de segmentos';

  @override
  String get promptMeasureSelect => 'Selecione o objeto a medir';

  @override
  String get promptMeasureStep => 'Digite o comprimento do segmento';

  @override
  String get noteDivideUnsupported =>
      'Não é possível colocar pontos ao longo desse objeto';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pontos adicionados: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Especifique o primeiro ponto de origem';

  @override
  String get promptAlignTo1 => 'Especifique o primeiro ponto de destino';

  @override
  String get promptAlignFrom2 =>
      'Especifique o segundo ponto de origem (Enter para apenas mover)';

  @override
  String get promptAlignTo2 => 'Especifique o segundo ponto de destino';

  @override
  String get promptAlignFrom3 =>
      'Especifique o terceiro ponto de origem (Enter para continuar)';

  @override
  String get promptAlignTo3 => 'Especifique o terceiro ponto de destino';

  @override
  String get promptAlignScale =>
      'Dimensionar os objetos pelos pontos de alinhamento? <Não>';

  @override
  String get helpMview =>
      'Mostrar o modelo em um layout, em uma janela de visualização';

  @override
  String get keywordFit => 'Ajustar';

  @override
  String get noteViewportOnLayout =>
      'As janelas de visualização ficam em um layout. Abra um layout primeiro.';

  @override
  String get commandSelectSimilar => 'Selecionar semelhantes';

  @override
  String get commandIsolateObjects => 'Isolar objetos';

  @override
  String get commandHideObjects => 'Ocultar objetos';

  @override
  String get commandShowHidden => 'Mostrar objetos ocultos';

  @override
  String get helpSelectSimilar =>
      'Selecionar objetos semelhantes aos escolhidos';

  @override
  String get helpIsolateObjects => 'Ocultar tudo menos os objetos escolhidos';

  @override
  String get helpLayiso => 'Mostrar apenas as camadas dos objetos escolhidos';

  @override
  String get helpLayuniso =>
      'Recuperar as camadas que o LAYISO ocultou ou bloqueou';

  @override
  String get helpLayoff => 'Desativar as camadas dos objetos escolhidos';

  @override
  String get keywordSettings => 'Configurações';

  @override
  String get keywordOff => 'Desativar';

  @override
  String promptSimilarBy(String properties) {
    return 'Mesmo tipo e: $properties';
  }

  @override
  String get promptLayisoOthers => 'Outras camadas';

  @override
  String get noteNothingHidden => 'Nenhum objeto oculto';

  @override
  String get noteNoIsolatedLayers => 'Nenhuma camada a recuperar';

  @override
  String get keywordLayer => 'Camada';

  @override
  String get keywordColor => 'Cor';

  @override
  String get keywordLinetype => 'Tipo de linha';

  @override
  String get keywordLineweight => 'Espessura de linha';

  @override
  String get keywordName => 'Nome';

  @override
  String get keywordLock => 'Bloquear';

  @override
  String get commandDonut => 'Anel';

  @override
  String get helpSpline => 'Curva suave por pontos';

  @override
  String get helpXline => 'Linha de construção sem extremidades';

  @override
  String get helpRay => 'Linha que começa em um ponto e não termina';

  @override
  String get helpDonut => 'Anel ou disco preenchido';

  @override
  String get helpList => 'Mostrar camada, posição e tamanho de objetos';

  @override
  String get helpId => 'Mostrar as coordenadas de um ponto';

  @override
  String get helpCal => 'Fazer um cálculo';

  @override
  String get promptExpression => 'Digite um cálculo';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertical';

  @override
  String get keywordBisect => 'Bissetriz';

  @override
  String get keywordThrough => 'Por ponto';

  @override
  String get keywordMethod => 'Método';

  @override
  String get keywordFitPoints => 'Ajuste';

  @override
  String get keywordControl => 'Controle';

  @override
  String get promptThroughPoint => 'Especifique o ponto de passagem';

  @override
  String get promptXlineAngle => 'Digite o ângulo da linha <0>';

  @override
  String get promptSelectLine => 'Selecione uma linha reta';

  @override
  String get promptAngleVertex => 'Especifique o vértice do ângulo';

  @override
  String get promptAngleStart => 'Especifique o ponto inicial do ângulo';

  @override
  String get promptAngleEnd => 'Especifique o ponto final do ângulo';

  @override
  String get promptOffsetOrThrough =>
      'Especifique a distância de deslocamento <Por ponto>';

  @override
  String get noteNotALine => 'Esse objeto não é uma linha reta';

  @override
  String get promptSplineMethod =>
      'Desenhar por pontos de ajuste ou por vértices de controle?';

  @override
  String get promptFirstControlPoint =>
      'Especifique o primeiro vértice de controle';

  @override
  String get promptNextControlPoint =>
      'Especifique o próximo vértice de controle';

  @override
  String get promptStartTangent =>
      'Especifique a tangente inicial (Enter para um final natural)';

  @override
  String get promptEndTangent =>
      'Especifique a tangente final (Enter para um final natural)';

  @override
  String promptDonutInner(String diameter) {
    return 'Especifique o diâmetro interno <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Especifique o diâmetro externo <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Especifique o centro do anel (Enter para concluir)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objetos: $countString, comprimento total $length';
  }

  @override
  String get helpDimradius => 'Raio de um círculo ou arco';

  @override
  String get helpDimdiameter => 'Diâmetro de um círculo ou arco';

  @override
  String get helpDimangular =>
      'Ângulo entre linhas, de um arco ou em um vértice';

  @override
  String get helpDimordinate => 'Coordenada X ou Y de um ponto';

  @override
  String get helpDimcontinue => 'Cotas em sequência a partir da última';

  @override
  String get helpDimbaseline => 'Cotas com a mesma origem da última';

  @override
  String get keywordAligned => 'Alinhada';

  @override
  String get keywordAngular => 'Angular';

  @override
  String get keywordOrdinate => 'Coordenada';

  @override
  String get keywordContinue => 'Contínua';

  @override
  String get keywordBaseline => 'Linha de base';

  @override
  String get keywordSelect => 'Selecionar';

  @override
  String get keywordXdatum => 'Coordenada X';

  @override
  String get keywordYdatum => 'Coordenada Y';

  @override
  String get promptDimArc => 'Selecione arco ou círculo';

  @override
  String get promptDimAngle =>
      'Selecione arco, círculo ou linha (Enter para indicar um vértice)';

  @override
  String get promptDimSecondLine => 'Selecione a segunda linha';

  @override
  String get promptDimVertex => 'Especifique o vértice do ângulo';

  @override
  String get promptDimAngleFirst =>
      'Especifique a primeira extremidade do ângulo';

  @override
  String get promptDimAngleSecond =>
      'Especifique a segunda extremidade do ângulo';

  @override
  String get promptDimArcLocation => 'Especifique a posição do arco de cota';

  @override
  String get promptDimFeature => 'Especifique o ponto a cotar';

  @override
  String get promptDimLeaderEnd =>
      'Especifique a extremidade da linha de chamada';

  @override
  String get promptDimSelect =>
      'Selecione a cota a continuar, perto da extremidade a usar';

  @override
  String get noteDimArc => 'Selecione um arco ou um círculo.';

  @override
  String get noteDimAngle => 'Selecione um arco, um círculo ou uma linha.';

  @override
  String get noteDimLine => 'Selecione uma linha.';

  @override
  String get noteDimParallel =>
      'Essas linhas são paralelas, portanto não há ângulo entre elas.';

  @override
  String get noteDimNone => 'Ainda não há uma cota a partir da qual continuar.';

  @override
  String get noteDimContinue =>
      'Cotas de raio e diâmetro não podem ser continuadas.';

  @override
  String get commandPedit => 'Editar polilinha';

  @override
  String get helpPedit =>
      'Editar uma polilinha: unir, largura, vértices, curvas';

  @override
  String get keywordOpen => 'Abrir';

  @override
  String get keywordDecurve => 'Endireitar';

  @override
  String get keywordReverse => 'Inverter';

  @override
  String get keywordAddVertex => 'Adicionar vértice';

  @override
  String get keywordRemoveVertex => 'Remover vértice';

  @override
  String get keywordMultiple => 'Múltiplo';

  @override
  String get promptPedit => 'Selecione uma polilinha, linha ou arco';

  @override
  String get promptPeditOption => 'Escolha o que alterar (Enter para concluir)';

  @override
  String get promptPeditWidth =>
      'Especifique a nova largura para todos os segmentos';

  @override
  String get promptAddVertex =>
      'Clique na polilinha onde adicionar um vértice (Enter ao terminar)';

  @override
  String get promptPlaceVertex => 'Especifique a posição do novo vértice';

  @override
  String get promptRemoveVertex =>
      'Clique em um vértice para remover (Enter ao terminar)';

  @override
  String get notePeditUnsupported =>
      'Só polilinhas, linhas e arcos podem ser editados assim';

  @override
  String get notePeditNoCurve => 'Uma curva precisa de pelo menos três pontos';

  @override
  String get noteVertexNeeded => 'A polilinha precisa dos vértices restantes';

  @override
  String get osnapTangent => 'Tangente';

  @override
  String get osnapNone => 'Nenhum';

  @override
  String noteNoSnap(String snap) {
    return 'Não encontrado aqui: $snap';
  }

  @override
  String get noteHeightIgnored => 'O valor Z foi ignorado';

  @override
  String get helpMspace =>
      'Trabalhar no modelo dentro de uma janela de visualização do layout';

  @override
  String get helpPspace => 'Voltar da janela de visualização para o layout';

  @override
  String get noteNoViewport =>
      'Este layout não tem janela de visualização para trabalhar. Desenhe uma com MVIEW.';

  @override
  String get freezeInViewport => 'Congelar nesta janela de visualização';

  @override
  String get thawInViewport => 'Descongelar nesta janela de visualização';

  @override
  String get keywordStyle => 'Estilo';

  @override
  String get newLayout => 'Novo layout';

  @override
  String get copyLayout => 'Copiar layout';

  @override
  String get renameLayout => 'Renomear layout';

  @override
  String get deleteLayout => 'Excluir layout';

  @override
  String get pageSetup => 'Configurar página';

  @override
  String get layoutMenu => 'Opções do layout';

  @override
  String get layoutNameTaken => 'Já existe um layout com esse nome';

  @override
  String get layoutNameInvalid =>
      'Um nome não pode ter mais de 255 caracteres nem conter < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Nuvem de revisão';

  @override
  String get commandOverkill => 'Remover duplicados';

  @override
  String get commandPurge => 'Limpar';

  @override
  String get helpCloud => 'Nuvem de revisão ao redor de uma alteração';

  @override
  String get helpOverkill => 'Remover objetos duplicados e sobrepostos';

  @override
  String get helpPurge => 'Remover blocos, camadas e estilos que nada usa';

  @override
  String get keywordArcLength => 'Comprimento do arco';

  @override
  String get keywordRectangular => 'Retangular';

  @override
  String get keywordPolygonal => 'Poligonal';

  @override
  String get keywordBlocks => 'Blocos';

  @override
  String get keywordLayers => 'Camadas';

  @override
  String get keywordLinetypes => 'Tipos de linha';

  @override
  String get keywordTextStyles => 'Estilos de texto';

  @override
  String get keywordDimStyles => 'Estilos de cota';

  @override
  String promptCloudArc(String length) {
    return 'Especifique o comprimento do arco <$length>';
  }

  @override
  String get promptCloudObject => 'Selecione o objeto a transformar em nuvem';

  @override
  String get promptPurge => 'Escolha o que remover (Enter para concluir)';

  @override
  String get noteCloudUnsupported => 'Esse objeto não pode virar uma nuvem';

  @override
  String get noteNoDuplicates =>
      'Nenhum objeto duplicado ou sobreposto encontrado';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicados removidos: $duplicatesString, unidos a outros: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nada sem uso para remover';

  @override
  String noteUnused(String list) {
    return 'Sem uso: $list';
  }

  @override
  String notePurged(String list) {
    return 'Removidos: $list';
  }

  @override
  String get promptBlocksAlong =>
      'Girar os blocos para acompanhar o objeto? <Sim>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocos adicionados: $countString';
  }

  @override
  String get commandClipViewport => 'Recortar janela de visualização';

  @override
  String get helpVpclip => 'Recortar uma janela de visualização em outra forma';

  @override
  String get promptViewport => 'Selecione uma janela de visualização';

  @override
  String get promptViewportShape =>
      'Selecione um objeto fechado para a borda da janela de visualização';

  @override
  String get noteViewportShape =>
      'Uma janela de visualização pode ser recortada por uma polilinha fechada, um círculo, uma elipse ou uma spline fechada que esteja plana na folha.';

  @override
  String get keywordDelete => 'Excluir';

  @override
  String get promptLeaderStart => 'Especifique para onde a seta aponta';

  @override
  String get promptLeaderNext =>
      'Especifique o próximo ponto (Enter para escrever a nota)';

  @override
  String get promptLeaderText => 'Digite a nota (Enter para nenhuma)';

  @override
  String get helpLeader => 'Seta com uma nota';

  @override
  String get promptPolyline2d => 'Selecione uma polilinha 2D';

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

    return 'Cantos alterados: $doneString, sem alteração: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER funciona com linhas e com dois segmentos da mesma polilinha 2D.';

  @override
  String get keywordArea => 'Área';

  @override
  String get keywordDimensions => 'Dimensões';

  @override
  String promptLineWidth(String width) {
    return 'Especifique a largura da linha <$width>';
  }

  @override
  String get promptRectArea => 'Digite a área do retângulo';

  @override
  String get promptRectWidth => 'Especifique a largura do retângulo';

  @override
  String get promptRectHeight => 'Especifique a altura do retângulo';

  @override
  String get promptRectSide =>
      'Clique no lado do canto onde o retângulo deve ficar';

  @override
  String get keywordTwoTangents => '2 tangentes, raio';

  @override
  String get keywordThreeTangents => '3 tangentes';

  @override
  String get promptTangentFirst =>
      'Selecione o primeiro objeto que o círculo toca';

  @override
  String get promptTangentSecond =>
      'Selecione o segundo objeto que o círculo toca';

  @override
  String get promptTangentThird =>
      'Selecione o terceiro objeto que o círculo toca';

  @override
  String promptTangentRadius(String radius) {
    return 'Especifique o raio do círculo <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Um círculo pode tocar linhas, arcos, círculos e polilinhas 2D.';

  @override
  String get noteNoTangentCircle => 'Nenhum círculo assim toca esses objetos.';

  @override
  String get commandExtrude => 'Extrudar';

  @override
  String get commandRevolve => 'Revolução';

  @override
  String get commandSweep => 'Varredura';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Criar um sólido elevando um contorno';

  @override
  String get helpRevolve =>
      'Criar um sólido girando um contorno em torno de um eixo';

  @override
  String get helpSweep =>
      'Criar um sólido levando um contorno ao longo de um caminho';

  @override
  String get helpLoft => 'Criar um sólido entre contornos sobrepostos';

  @override
  String get keywordTaper => 'Conicidade';

  @override
  String promptExtrudeHeight(String height) {
    return 'Especifique a altura da extrusão <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Especifique o ângulo de conicidade <$angle>';
  }

  @override
  String get promptAxisStart => 'Especifique o início do eixo';

  @override
  String get promptAxisEnd => 'Especifique o fim do eixo';

  @override
  String get promptAxisObject => 'Selecione uma linha como eixo';

  @override
  String promptRevolveAngle(String angle) {
    return 'Especifique o ângulo de revolução <$angle>';
  }

  @override
  String get promptSweepPath => 'Selecione o caminho da varredura';

  @override
  String get notePathUnsupported =>
      'Um caminho pode ser uma linha, uma curva, uma hélice ou uma polilinha 2D. Polilinhas 3D e linhas inclinadas ainda não funcionam.';

  @override
  String get promptLoftSection =>
      'Selecione contornos fechados de baixo para cima (Enter ao terminar)';

  @override
  String get promptLoftTip => 'Especifique o ponto onde o sólido termina';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Especifique a altura do contorno $number acima do anterior <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'É necessário um contorno fechado: um círculo, uma polilinha fechada, ou linhas e arcos que se encontram.';

  @override
  String noteSolidFailed(String reason) {
    return 'Não é possível criar o sólido: $reason';
  }

  @override
  String get commandUnion => 'União';

  @override
  String get commandSubtract => 'Subtração';

  @override
  String get commandIntersect => 'Interseção';

  @override
  String get helpUnion => 'Unir sólidos num só';

  @override
  String get helpSubtract => 'Subtrair sólidos de outros';

  @override
  String get helpIntersect => 'Manter apenas o que os sólidos têm em comum';

  @override
  String get promptSolidsToCombine =>
      'Selecione os sólidos a combinar (Enter ao terminar)';

  @override
  String get promptSolidsToCutAway =>
      'Selecione os sólidos a subtrair (Enter ao terminar)';

  @override
  String get noteNeedsSolids => 'Não foram selecionados sólidos suficientes.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Deixados de fora: $countString. Peças de chapa, peças espelhadas ou esticadas e outros objetos não podem ser combinados.';
  }

  @override
  String get noteSeenFromEdge =>
      'Rode um pouco a vista: o plano de desenho é visto de lado';

  @override
  String get showAllLayers => 'Mostrar todas as camadas';

  @override
  String get hideAllLayers => 'Ocultar todas as camadas';

  @override
  String get promptPartsToCutFrom =>
      'Selecione sólidos ou uma peça de chapa de onde cortar (Enter ao terminar)';

  @override
  String get noteSheetAlone =>
      'A chapa é cortada uma peça de cada vez. As outras peças foram ignoradas.';

  @override
  String get commandScanAlign => 'Alinhar digitalização';

  @override
  String get helpScanAlign =>
      'Nivelar uma digitalização 3D, colocá-la em esquadro e no zero';

  @override
  String get promptScanLevel =>
      'Clique no piso ou em outra superfície para nivelar, ou pressione Enter para pular';

  @override
  String get promptScanSquare =>
      'Clique em uma parede ou lado para alinhar com X e Y, ou pressione Enter para pular';

  @override
  String get promptScanZero =>
      'Clique no ponto que ficará em X 0, Y 0, ou pressione Enter para terminar';

  @override
  String get promptScanLooking => 'Procurando o piso e as paredes…';

  @override
  String get keywordAutomatic => 'Automático';

  @override
  String get noteNeedsScan => 'Clique em uma digitalização 3D, na vista 3D';

  @override
  String get noteScanNotFlat => 'Nenhuma superfície plana encontrada ali';

  @override
  String get noteScanNotUpright =>
      'Isso é horizontal. Clique em algo vertical.';

  @override
  String measureGap(String length) {
    return 'Entre superfícies $length';
  }

  @override
  String get helpMove3d =>
      'Mover objetos em qualquer direção, também para cima e para baixo';

  @override
  String get helpRotate3d =>
      'Rotacionar objetos em torno de um eixo que passa por um ponto';

  @override
  String get helpRotateAxis =>
      'Rotacionar objetos em torno de qualquer reta no espaço';

  @override
  String get helpScale3d =>
      'Dimensionar objetos em relação a um ponto no espaço';

  @override
  String get helpMirror3d => 'Espelhar objetos em qualquer plano';

  @override
  String get helpArray3d =>
      'Copiar objetos em linhas, colunas e níveis, ou em torno de um eixo';

  @override
  String get promptAxisThrough => 'Especifique um ponto no eixo';

  @override
  String get promptAxisCurve => 'Selecione uma linha, círculo ou arco';

  @override
  String get promptAxisDirection => 'Especifique a direção do eixo';

  @override
  String get promptAngleOrStart =>
      'Especifique o ângulo de rotação ou o ponto inicial';

  @override
  String get promptPlaneFirst =>
      'Especifique o primeiro ponto do plano de espelhamento';

  @override
  String get promptPlaneSecond =>
      'Especifique o segundo ponto do plano de espelhamento';

  @override
  String get promptPlaneThird =>
      'Especifique o terceiro ponto do plano de espelhamento';

  @override
  String get promptPlaneThrough => 'Especifique um ponto no plano';

  @override
  String get promptPlaneFacing =>
      'Especifique um ponto para o qual o plano está voltado';

  @override
  String get promptPlaneObject =>
      'Selecione um círculo, arco, polilinha plana ou face';

  @override
  String get promptArrayType => 'Especifique o tipo de matriz';

  @override
  String get promptArrayLevels => 'Digite o número de níveis <1>';

  @override
  String get promptArrayLevelGap => 'Especifique a distância entre níveis';

  @override
  String get promptArrayTurn => 'Rotacionar as cópias?';

  @override
  String get noteNoAxis => 'Esse objeto não tem eixo';

  @override
  String get noteNoPlane => 'Esse objeto não é plano';

  @override
  String get keywordXaxis => 'Eixo X';

  @override
  String get keywordYaxis => 'Eixo Y';

  @override
  String get keywordZaxis => 'Eixo Z';

  @override
  String get keywordFree => 'Livre';

  @override
  String get keywordView => 'Vista';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Cortar digitalização';

  @override
  String get helpScanSlice =>
      'Cortar uma digitalização 3D em linhas, arcos e círculos';

  @override
  String get promptScanSlice =>
      'Clique na digitalização na altura do corte, ou digite a altura';

  @override
  String get promptScanSliceFrom =>
      'Clique em um ponto por onde passa o corte vertical';

  @override
  String get promptScanSliceTo =>
      'Clique em um segundo ponto para o corte vertical';

  @override
  String get promptScanThickness =>
      'Digite a espessura da camada de pontos, ou pressione Enter para automático';

  @override
  String get promptScanCutting => 'Procurando linhas e arcos…';

  @override
  String get keywordUpright => 'Vertical';

  @override
  String get keywordLevel => 'Horizontal';

  @override
  String get keywordThickness => 'Espessura';

  @override
  String get noteScanNothingCut =>
      'Nenhuma linha encontrada ali. Tente outra altura ou outro lugar.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contornos desenhados',
      one: '1 contorno desenhado',
    );
    return '$_temp0 na camada Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Peças de chapa não são dimensionadas: altere as medidas delas';

  @override
  String get noteDimUnsure =>
      'Não é possível saber a medida real entre estes pontos nesta vista, por isso a cota mostra um ponto de interrogação vermelho. Escolha pontos em arestas da peça ou uma vista que a mostre de frente.';

  @override
  String get noteDimAtAngle =>
      'Esta vista está inclinada, então a medida é a da folha. Escolha os dois pontos em arestas do modelo para obter a medida real.';

  @override
  String get commandHelix => 'Hélice';

  @override
  String get helpHelix =>
      'Desenhar uma hélice para varrer uma mola ou uma rosca ao longo dela';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Especifique o raio superior <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Especifique o diâmetro superior <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Especifique a altura da hélice <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Especifique o número de voltas <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Especifique a altura de cada volta <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Uma hélice pode ter até 500 voltas.';

  @override
  String get keywordTurns => 'Voltas';

  @override
  String get keywordPitch => 'Passo';

  @override
  String get keywordLeftHand => 'À esquerda';

  @override
  String get keywordRightHand => 'À direita';

  @override
  String get noteFitsRefuse => 'Os encaixes não permitem isso: nada foi movido';

  @override
  String get noteFitsShort => 'Os encaixes impediram que chegasse até lá';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Peças encaixadas movidas junto: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Peças que perderam os encaixes: $countString';
  }

  @override
  String get commandViewportSettings =>
      'Configurações da janela de visualização';

  @override
  String get helpVpset =>
      'Nome, escala, vista e bloqueio de uma janela de visualização';

  @override
  String get promptViewportSetting => 'O que alterar';

  @override
  String get promptViewportName => 'Nome da janela de visualização';

  @override
  String get promptViewportScale => 'Escala, por exemplo 1:50';

  @override
  String get promptViewportView => 'De onde olhar';

  @override
  String get noteViewportLocked =>
      'A janela de visualização está bloqueada. Desbloqueie-a para mudar a escala ou a vista.';

  @override
  String get keywordOn => 'Ligar';

  @override
  String get keywordUnlock => 'Desbloquear';

  @override
  String get viewCurrent => 'Vista 3D atual';

  @override
  String get viewTop => 'Superior';

  @override
  String get viewBottom => 'Inferior';

  @override
  String get viewFront => 'Frontal';

  @override
  String get viewBack => 'Posterior';

  @override
  String get viewLeft => 'Esquerda';

  @override
  String get viewRight => 'Direita';

  @override
  String get viewSouthwest => 'Isométrica sudoeste';

  @override
  String get viewSoutheast => 'Isométrica sudeste';

  @override
  String get viewNortheast => 'Isométrica nordeste';

  @override
  String get viewNorthwest => 'Isométrica noroeste';

  @override
  String get commandViewBase => 'Vista 2D';

  @override
  String get commandViewProj => 'Vista projetada';

  @override
  String get commandFlatshot => 'Linhas planas';

  @override
  String get helpViewBase =>
      'Desenhar peças 3D de um lado e depois os lados vizinhos';

  @override
  String get helpViewProj => 'Desenhar os lados vizinhos de uma vista 2D';

  @override
  String get helpFlatshot =>
      'Desenhar peças 3D como são vistas agora, em linhas simples';

  @override
  String get promptSelectParts =>
      'Selecione peças 3D ou pressione Enter para o modelo inteiro';

  @override
  String get promptViewSide => 'Escolha o lado a ver';

  @override
  String promptViewScale(String scale) {
    return 'Especifique a escala da vista, como 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Selecione uma vista 2D';

  @override
  String get promptViewPosition => 'Especifique a posição da vista';

  @override
  String get promptProjectedView =>
      'Especifique a posição de uma vista projetada ou pressione Enter para terminar';

  @override
  String get noteNoParts => 'Não há peças 3D para desenhar';

  @override
  String get noteHiddenLinesOn => 'As linhas ocultas serão mostradas';

  @override
  String get noteHiddenLinesOff => 'As linhas ocultas não serão mostradas';

  @override
  String get noteTangentLinesOn => 'As linhas tangentes serão mostradas';

  @override
  String get noteTangentLinesOff => 'As linhas tangentes não serão mostradas';

  @override
  String noteNotAScale(String text) {
    return '$text não é uma escala';
  }

  @override
  String get keywordOrientation => 'Orientação';

  @override
  String get keywordHidden => 'Linhas ocultas';

  @override
  String get keywordTangent => 'Linhas tangentes';

  @override
  String get keywordThirdAngle => 'Terceiro diedro';

  @override
  String get keywordFirstAngle => 'Primeiro diedro';

  @override
  String get keywordSwIso => 'Isométrica sudoeste';

  @override
  String get keywordSeIso => 'Isométrica sudeste';

  @override
  String get keywordNeIso => 'Isométrica nordeste';

  @override
  String get keywordNwIso => 'Isométrica noroeste';

  @override
  String get promptExtrudeFrom =>
      'Especifique um ponto e depois quanto a outra extremidade se desloca de lado';

  @override
  String get promptExtrudeTo =>
      'Especifique para onde vai a outra extremidade a partir desse ponto';

  @override
  String get promptExtrudePath =>
      'Selecione uma linha inclinada ou uma curva a seguir';

  @override
  String get keywordPath => 'Caminho';

  @override
  String get keywordSmooth => 'Suave';

  @override
  String get keywordStraight => 'Reto';

  @override
  String get keywordNormal => 'Extremidades perpendiculares';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count cotas de layouts já não correspondem ao modelo. Elas estão marcadas em vermelho: arraste as extremidades para o lugar certo.',
      one: '1 cota de um layout já não corresponde ao modelo. Ela está marcada em vermelho: arraste as extremidades para o lugar certo.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Vista em corte';

  @override
  String get helpViewSection =>
      'Cortar as peças ao longo de uma linha em uma vista 2D';

  @override
  String get promptSectionStart => 'Especifique o início da linha de corte';

  @override
  String get promptSectionNext =>
      'Especifique o próximo ponto da linha de corte';

  @override
  String get promptSectionMiddle =>
      'Especifique onde o corte termina, no meio das peças';

  @override
  String get promptSectionPosition => 'Especifique a posição da vista em corte';

  @override
  String get keywordFullSection => 'Corte total';

  @override
  String get keywordHalfSection => 'Meio corte';

  @override
  String get keywordSteppedSection => 'Corte em desvio';

  @override
  String get commandScanFit => 'Ajustar peça à digitalização';

  @override
  String get helpScanFit =>
      'Ajustar uma peça de chapa editável à sua digitalização 3D';

  @override
  String get commandScanCompare => 'Comparar digitalização com peças';

  @override
  String get helpScanCompare =>
      'Mostrar em cores a distância entre uma digitalização 3D e as peças';

  @override
  String get keywordRound => 'Arredondar';

  @override
  String get keywordOtherside => 'Outro lado';

  @override
  String promptScanFit(String size) {
    return 'Pressione Enter para ajustar uma peça de chapa à digitalização, com medidas arredondadas para $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Clique na digitalização à qual ajustar uma peça de chapa, com medidas arredondadas para $size';
  }

  @override
  String get promptScanFitRound =>
      'Digite para quanto arredondar as medidas, ou 0 para mantê-las como medidas';

  @override
  String get promptScanFitThickness =>
      'Digite a espessura da chapa, ou pressione Enter para medi-la';

  @override
  String get promptScanFitting => 'Procurando faces planas, dobras e furos…';

  @override
  String get promptScanComparing =>
      'Medindo a distância da digitalização às peças…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Chapa com $thickness de espessura (medida $measured), dobras: $bends, furos: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Chapa com $thickness de espessura, dobras: $bends, furos: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Metade da digitalização está a até $half da peça, 95% a até $most';
  }

  @override
  String get noteScanUnproven =>
      'Ainda não comprovado com digitalizações reais. Confira as medidas na peça real antes de fabricar algo.';

  @override
  String get noteScanSideUnknown =>
      'A digitalização não mostra de que lado está o material. Se estiver errado, desfaça e use “Outro lado”.';

  @override
  String get noteScanOtherSideOn =>
      'O material vai para o outro lado da digitalização';

  @override
  String get noteScanOtherSideOff =>
      'O material vai para o lado provável da digitalização';

  @override
  String noteScanLeftOut(int count) {
    return 'Pedaços planos deixados de fora por não haver dobra que os una: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Falhas da digitalização preenchidas: $count. Confira se nenhuma é um furo.';
  }

  @override
  String get noteScanFewEdges =>
      'As bordas da chapa quase não estão na digitalização, por isso o contorno é menos certo';

  @override
  String get noteScanOneSide =>
      'Só um lado da chapa está na digitalização, por isso a espessura não pode ser medida';

  @override
  String get noteScanNoSheet =>
      'Nenhuma chapa plana encontrada na digitalização';

  @override
  String get noteScanNoFit => 'Nenhuma peça de chapa se ajusta à digitalização';

  @override
  String get noteScanNoPart => 'Nenhuma peça está perto da digitalização';

  @override
  String get scanLegendInside => 'Dentro';

  @override
  String get scanLegendOutside => 'Fora';

  @override
  String get scanLegendFar => 'Cinza não está perto de uma peça';

  @override
  String get commandViewEdit => 'Editar vista';

  @override
  String get helpViewEdit => 'Alterar as linhas e a escala das vistas 2D';

  @override
  String get promptSelectViews => 'Selecione vistas 2D';

  @override
  String get promptEditView =>
      'Escolha o que alterar ou pressione Enter para terminar';

  @override
  String get noteNoViews =>
      'Não há nenhuma vista 2D de peças 3D entre estes objetos';

  @override
  String get noteCenterLinesOn => 'As linhas de centro serão mostradas';

  @override
  String get noteCenterLinesOff => 'As linhas de centro não serão mostradas';

  @override
  String get keywordCenterLines => 'Linhas de centro';

  @override
  String get commandFourViews => 'Quatro vistas';

  @override
  String get helpVports =>
      'Vistas frontal, superior, lateral e de canto do modelo em um layout';

  @override
  String promptFourViews(String projection) {
    return 'Primeiro canto das quatro vistas ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Não há nada para mostrar no modelo, ou não há espaço para as vistas.';

  @override
  String get commandAlignViewport => 'Alinhar janelas de visualização';

  @override
  String get helpVpalign =>
      'Alinhar o que uma janela de visualização mostra com outra';

  @override
  String get promptAlignViewportTo => 'Janela de visualização de referência';

  @override
  String get promptAlignViewport => 'Janela de visualização a alinhar';

  @override
  String get noteViewportsNotInLine =>
      'Estas duas vistas não têm nenhuma direção em comum para alinhar.';

  @override
  String get selectLayerObjects => 'Selecionar seus objetos';

  @override
  String get zoomToLayer => 'Aplicar zoom à camada';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Não há nada na camada $layer para mostrar ou selecionar aqui.';
  }

  @override
  String get commandLayerCurrent => 'Definir camada atual';

  @override
  String get commandToCurrentLayer => 'Mover para a camada atual';

  @override
  String get commandThawLayers => 'Descongelar todas as camadas';

  @override
  String get commandTurnOnLayers => 'Ativar todas as camadas';

  @override
  String get promptLayerObject => 'Selecione um objeto da camada';

  @override
  String noteCurrentLayer(String name) {
    return 'Camada atual: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'A camada atual não pode ser congelada';

  @override
  String get commandViewportLayers => 'Camadas da janela de visualização';

  @override
  String get helpVplayer =>
      'Ocultar ou mudar a cor de camadas em apenas uma janela';

  @override
  String get promptViewportLayers =>
      'Clique em um objeto da camada ou digite nomes de camadas';

  @override
  String promptViewportLayer(String layers) {
    return '$layers nesta janela de visualização';
  }

  @override
  String get promptLayerColor =>
      'Número da cor (1 a 255) ou vermelho,verde,azul';

  @override
  String noteNoSuchLayer(String name) {
    return 'Nenhuma camada se chama $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name não é uma cor';
  }

  @override
  String get keywordReset => 'Redefinir';

  @override
  String onlyInViewport(String viewport) {
    return 'Somente em $viewport';
  }

  @override
  String get colorInViewport => 'Cor nesta janela de visualização';

  @override
  String get colorAsLayer => 'Igual à camada';

  @override
  String get undoRenameBlock => 'Renomear bloco';

  @override
  String get undoDeleteBlock => 'Excluir bloco';

  @override
  String get selectBlockCopies => 'Selecionar suas cópias';

  @override
  String get zoomToBlockCopies => 'Zoom nas suas cópias';

  @override
  String noteBlockNotHere(String name) {
    return 'O bloco \"$name\" não tem aqui nenhuma cópia para mostrar ou selecionar.';
  }

  @override
  String get commandViewDetail => 'Vista de detalhe';

  @override
  String get helpViewDetail => 'Desenhar parte de uma vista 2D em escala maior';

  @override
  String get promptDetailCenter => 'Especifique o centro do detalhe';

  @override
  String get promptDetailRadius => 'Especifique o raio do detalhe';

  @override
  String get promptDetailPosition =>
      'Especifique a posição da vista de detalhe';

  @override
  String get commandViewBreak => 'Vista interrompida';

  @override
  String get helpViewBreak => 'Omitir o meio de uma vista 2D longa';

  @override
  String get promptBreakStart => 'Especifique o início da interrupção';

  @override
  String get promptBreakEnd => 'Especifique o fim da interrupção';

  @override
  String get noteBreakTooShort =>
      'A interrupção é curta demais para omitir algo';

  @override
  String get keywordRestoreView => 'Restaurar';

  @override
  String get commandViewUpdate => 'Atualizar vistas';

  @override
  String get helpViewUpdate =>
      'Desenhar as vistas 2D novamente após alterar as peças';

  @override
  String get promptUpdateViews =>
      'Selecione vistas 2D ou pressione Enter para todas';

  @override
  String get noteViewsUpdated => 'As vistas estão atualizadas';

  @override
  String get noteViewsKept =>
      'As vistas de peças que não existem mais ficaram como estavam. As outras estão atualizadas.';

  @override
  String get commandRuledShell => 'Transição regrada';

  @override
  String get helpRuledShell =>
      'Dobrar uma chapa entre dois contornos, como para um duto';

  @override
  String get keywordInside => 'Interior';

  @override
  String get keywordOutside => 'Exterior';

  @override
  String get promptRuledLower =>
      'Selecione o contorno inferior, fechado ou aberto';

  @override
  String get promptRuledUpper => 'Selecione o contorno superior';

  @override
  String promptRuledHeight(String distance) {
    return 'Especifique a altura do contorno superior acima do inferior <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Especifique a espessura da chapa <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Especifique o raio interno de dobra <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Escolha um círculo, um arco ou uma polilinha sem curvas livres.';

  @override
  String get noteRuledMixed =>
      'Os dois contornos devem ser fechados, ou os dois abertos.';

  @override
  String get commandXattach => 'Anexar desenho';

  @override
  String get commandXref => 'Referência externa';

  @override
  String get helpXref =>
      'Recarregar, desanexar ou vincular uma referência externa';

  @override
  String promptXrefPlace(String name) {
    return 'Especifique onde fica $name';
  }

  @override
  String get promptXrefName => 'Digite o nome da referência';

  @override
  String promptXrefAction(String name) {
    return 'O que fazer com $name?';
  }

  @override
  String get noteNoXrefs => 'Este desenho não mostra outros arquivos.';

  @override
  String noteXrefNotRead(String name) {
    return 'O arquivo de $name não foi lido.';
  }

  @override
  String get keywordReload => 'Recarregar';

  @override
  String get keywordDetach => 'Desanexar';

  @override
  String get keywordBind => 'Vincular';

  @override
  String get noteSheetJoinAlone =>
      'Os sólidos são unidos a uma peça de chapa de cada vez. As outras peças ficaram de fora.';

  @override
  String get commandPull => 'Empurrar e puxar';

  @override
  String get helpPull =>
      'Puxar uma face plana de um sólido para fora ou empurrá-la para dentro';

  @override
  String get promptPullFace => 'Selecione uma face plana de um sólido';

  @override
  String get promptPullDistance =>
      'Indique quanto puxar a face, abaixo de zero para a empurrar';

  @override
  String get notePullFlat => 'Só é possível puxar faces planas de sólidos.';

  @override
  String get notePullSheet =>
      'Não é possível puxar as faces de peças de chapa. Altere antes o comprimento das abas.';

  @override
  String get notePullLinked =>
      'Essa peça pertence a outro arquivo. Altere-a lá.';

  @override
  String get notePullNone => 'Não há nenhum sólido nesse ponto.';

  @override
  String get commandCutView => 'Vista cortada';

  @override
  String get helpCutView =>
      'Cortar a vista 3D com um plano para ver o interior';

  @override
  String get promptCutFace =>
      'Clique numa face para cortar ao longo dela, ou dentro de um furo para cortar pelo meio';

  @override
  String get promptCutAt => 'Clique ou digite onde cortar';

  @override
  String get noteCutNothing => 'Não há nada em 3D para cortar.';

  @override
  String get keywordFlip => 'Inverter';

  @override
  String get commandShell => 'Esvaziar';

  @override
  String get helpShell => 'Esvaziar um sólido, deixando algumas faces abertas';

  @override
  String get promptShellFaces =>
      'Clique nas faces de um sólido que ficam abertas';

  @override
  String promptShellWall(String thickness) {
    return 'Clique em mais faces abertas ou digite a espessura das paredes, abaixo de zero para paredes por fora <$thickness>';
  }

  @override
  String get noteShellOther => 'Todas as faces têm de ser do mesmo sólido.';

  @override
  String get noteShellSheet => 'Peças de chapa não podem ser esvaziadas.';

  @override
  String get keywordClosed => 'Fechado';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Dizer de que são feitas as peças, para a aparência e o peso';

  @override
  String get promptMaterialParts => 'Selecione peças';

  @override
  String promptMaterialNow(String material) {
    return 'Escolha um material, agora $material';
  }

  @override
  String get promptMaterial => 'Escolha um material';

  @override
  String get promptMaterialName => 'Digite o nome do material';

  @override
  String promptMaterialDensity(String density) {
    return 'Digite a densidade em g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Escolha o brilho da superfície';

  @override
  String get noteMaterialNone =>
      'Nenhum destes é uma peça que possa ter material.';

  @override
  String get noteMaterialDensity => 'A densidade tem de ser maior que zero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Peso: $mass kg';
  }

  @override
  String get keywordOther => 'Outro';

  @override
  String get keywordNone => 'Nenhum';

  @override
  String get keywordFinish => 'Acabamento';

  @override
  String get materialSteel => 'Aço';

  @override
  String get materialStainless => 'Aço inoxidável';

  @override
  String get materialGalvanized => 'Aço galvanizado';

  @override
  String get materialPainted => 'Aço pintado';

  @override
  String get materialAluminum => 'Alumínio';

  @override
  String get materialBrass => 'Latão';

  @override
  String get materialCopper => 'Cobre';

  @override
  String get materialPlastic => 'Plástico';

  @override
  String get materialRubber => 'Borracha';

  @override
  String get materialWood => 'Madeira';

  @override
  String get finishPlain => 'Simples';

  @override
  String get finishMatte => 'Fosco';

  @override
  String get finishGlossy => 'Brilhante';

  @override
  String get finishBrushed => 'Escovado';

  @override
  String get finishPolished => 'Polido';

  @override
  String get commandLight => 'Luz';

  @override
  String get helpLight => 'Escolher de onde vem a luz na vista 3D';

  @override
  String get promptLight => 'Clique de onde vem a luz';

  @override
  String promptLightSide(String angle) {
    return 'Digite quanto vem da direita, em graus, negativo para a esquerda <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Digite a direção em planta, em graus a partir de X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Digite quanto vem de cima, em graus <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Digite o brilho em percentagem <$percent>';
  }

  @override
  String get noteLightNoView => 'Primeiro gire o desenho em 3D.';

  @override
  String get noteLightBrightness =>
      'O brilho tem de estar entre 20 e 300 por cento.';

  @override
  String get keywordBrightness => 'Brilho';

  @override
  String get keywordViewer => 'Observador';

  @override
  String get keywordModel => 'Modelo';
}
