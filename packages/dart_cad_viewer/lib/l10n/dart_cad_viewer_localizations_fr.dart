// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class DartCadViewerLocalizationsFr extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get cancel => 'Annuler';

  @override
  String get create => 'Créer';

  @override
  String get clear => 'Effacer';

  @override
  String get layersTitle => 'Calques';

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
  String get newLayer => 'Nouveau calque';

  @override
  String get layersShowAll => 'Tous';

  @override
  String get layersShowNone => 'Aucun';

  @override
  String get layersFilterHint => 'Filtrer les calques';

  @override
  String get noLayers => 'Aucun calque';

  @override
  String get noLayersMatch => 'Aucun calque correspondant';

  @override
  String get layerNameLabel => 'Nom';

  @override
  String get layerNameEmpty => 'Saisissez un nom';

  @override
  String get layerNameTaken => 'Un calque porte déjà ce nom';

  @override
  String get currentLayerTooltip =>
      'Calque courant : les nouveaux objets y sont placés';

  @override
  String get lockedLayerTooltip => 'Verrouillé : sélection impossible';

  @override
  String get showOnlyThisLayer => 'Afficher uniquement ce calque';

  @override
  String get makeLayerCurrent => 'Rendre courant';

  @override
  String get lockLayer => 'Verrouiller';

  @override
  String get unlockLayer => 'Déverrouiller';

  @override
  String get layerColor => 'Couleur';

  @override
  String get layerOptions => 'Options du calque';

  @override
  String get undoLayerColor => 'Couleur du calque';

  @override
  String get undoLockLayer => 'Verrouiller le calque';

  @override
  String get undoUnlockLayer => 'Déverrouiller le calque';

  @override
  String get freezeLayer => 'Geler';

  @override
  String get thawLayer => 'Libérer';

  @override
  String get renameLayer => 'Renommer';

  @override
  String get deleteLayer => 'Supprimer';

  @override
  String get deleteLayerBlocked =>
      'Le calque 0, le calque courant et les calques utilisés ne peuvent pas être supprimés';

  @override
  String get frozenLayerTooltip =>
      'Gelé : masqué, avec les blocs placés dessus';

  @override
  String get undoFreezeLayer => 'Geler le calque';

  @override
  String get undoThawLayer => 'Libérer le calque';

  @override
  String get undoRenameLayer => 'Renommer le calque';

  @override
  String get undoDeleteLayer => 'Supprimer le calque';

  @override
  String get undoLayerVisibility => 'Visibilité des calques';

  @override
  String get colorByLayer => 'DuCalque';

  @override
  String get colorByBlock => 'DuBloc';

  @override
  String get colorRed => 'Rouge';

  @override
  String get colorYellow => 'Jaune';

  @override
  String get colorGreen => 'Vert';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorBlue => 'Bleu';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Blanc';

  @override
  String get colorGray => 'Gris';

  @override
  String get colorLightGray => 'Gris clair';

  @override
  String get linetypeContinuous => 'Continu';

  @override
  String get lineweightDefault => 'Par défaut';

  @override
  String get modelSpace => 'Objet';

  @override
  String blockSpace(String name) {
    return 'Bloc : $name';
  }

  @override
  String get formatUnknown => 'Inconnu';

  @override
  String get osnapEndpoint => 'Extrémité';

  @override
  String get osnapMidpoint => 'Milieu';

  @override
  String get osnapCenter => 'Centre';

  @override
  String get osnapQuadrant => 'Quadrant';

  @override
  String get osnapNode => 'Nodal';

  @override
  String get osnapInsertion => 'Insertion';

  @override
  String get osnapIntersection => 'Intersection';

  @override
  String get osnapPerpendicular => 'Perpendiculaire';

  @override
  String get osnapNearest => 'Proche';

  @override
  String polarReadout(String angle) {
    return 'Polaire $angle°';
  }

  @override
  String get entityLine => 'Ligne';

  @override
  String get entityPoint => 'Point';

  @override
  String get entityCircle => 'Cercle';

  @override
  String get entityArc => 'Arc';

  @override
  String get entityEllipse => 'Ellipse';

  @override
  String get entityPolyline => 'Polyligne';

  @override
  String get entity3dPolyline => 'Polyligne 3D';

  @override
  String get entitySolid => 'Solide';

  @override
  String get entity3dFace => 'Face 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Texte';

  @override
  String get entityMText => 'Texte multiligne';

  @override
  String get entityDimension => 'Cotation';

  @override
  String get entityBlockReference => 'Référence de bloc';

  @override
  String get entityViewport => 'Fenêtre';

  @override
  String get entityHatch => 'Hachures';

  @override
  String get entityLeader => 'Ligne de repère';

  @override
  String get entityImage => 'Image';

  @override
  String get entityWipeout => 'Masque';

  @override
  String get entityMultiline => 'Multiligne';

  @override
  String get entityConstructionLine => 'Droite';

  @override
  String get entityRay => 'Demi-droite';

  @override
  String get entityTolerance => 'Tolérance';

  @override
  String get entityAttributeDefinition => 'Définition d\'attribut';

  @override
  String get commandLine => 'Ligne';

  @override
  String get commandPolyline => 'Polyligne';

  @override
  String get commandCircle => 'Cercle';

  @override
  String get commandArc => 'Arc';

  @override
  String get commandRectangle => 'Rectangle';

  @override
  String get commandText => 'Texte';

  @override
  String get commandAttribute => 'Attribut';

  @override
  String get commandBlock => 'Bloc';

  @override
  String get commandInsert => 'Insérer un bloc';

  @override
  String get commandEditBlock => 'Modifier le bloc';

  @override
  String get commandUpdateAttributes => 'Mettre à jour les attributs';

  @override
  String get commandPoint => 'Point';

  @override
  String get commandPolygon => 'Polygone';

  @override
  String get commandDimension => 'Cotation';

  @override
  String get commandHatch => 'Hachures';

  @override
  String get commandMove => 'Déplacer';

  @override
  String get commandCut => 'Couper';

  @override
  String get commandCopyBase => 'Copier avec point de base';

  @override
  String get commandPaste => 'Coller';

  @override
  String get commandPasteOriginal => 'Coller vers les coordonnées d’origine';

  @override
  String get keywordOriginal => 'Origine';

  @override
  String get noteClipboardEmpty => 'Rien n’a été copié';

  @override
  String get helpCopyclip => 'Copie des objets dans le presse-papiers';

  @override
  String get helpCutclip => 'Déplace des objets dans le presse-papiers';

  @override
  String get helpCopybase =>
      'Copie des objets dans le presse-papiers avec un point de base';

  @override
  String get helpPasteclip => 'Colle ce qui a été copié au pointeur';

  @override
  String get helpPasteorig => 'Colle ce qui a été copié à sa place d’origine';

  @override
  String get commandCopy => 'Copier';

  @override
  String get commandRotate => 'Rotation';

  @override
  String get commandScale => 'Echelle';

  @override
  String get commandMirror => 'Miroir';

  @override
  String get commandOffset => 'Décaler';

  @override
  String get commandStretch => 'Etirer';

  @override
  String get commandTrim => 'Ajuster';

  @override
  String get commandExtend => 'Prolonger';

  @override
  String get commandFillet => 'Raccord';

  @override
  String get commandChamfer => 'Chanfrein';

  @override
  String get commandBreak => 'Coupure';

  @override
  String get commandArray => 'Réseau';

  @override
  String get commandJoin => 'Joindre';

  @override
  String get commandExplode => 'Décomposer';

  @override
  String get commandMatchProperties => 'Copier les propriétés';

  @override
  String get commandErase => 'Effacer';

  @override
  String get helpLine => 'Dessine des segments de ligne';

  @override
  String get helpPline => 'Dessine une polyligne';

  @override
  String get helpCircle => 'Cercle par centre et rayon';

  @override
  String get helpArc => 'Arc par trois points';

  @override
  String get helpRectang => 'Rectangle par deux coins';

  @override
  String get helpEllipse => 'Ellipse par ses axes';

  @override
  String get helpPolygon => 'Polygone régulier par centre ou côté';

  @override
  String get helpText => 'Texte sur une ligne';

  @override
  String get helpMtext =>
      'Texte sur plusieurs lignes, renvoyé à la ligne dans un cadre';

  @override
  String get helpPoint => 'Point';

  @override
  String get helpAttdef =>
      'Texte dont chaque référence d\'un bloc a sa propre valeur';

  @override
  String get helpBlock =>
      'Créer un bloc à partir d\'objets, à insérer autant de fois que voulu';

  @override
  String get helpInsert => 'Insérer un bloc';

  @override
  String get helpBedit => 'Modifier un bloc partout où il est placé';

  @override
  String get helpBclose => 'Quitter le bloc en cours de modification';

  @override
  String get helpAttsync =>
      'Donner aux blocs placés les attributs actuels de leur bloc';

  @override
  String get helpDimlinear => 'Cote horizontale ou verticale';

  @override
  String get helpDimaligned => 'Cote alignée sur deux points';

  @override
  String get helpHatch => 'Remplir une zone ou des objets fermés';

  @override
  String get helpStretch =>
      'Etire les points situés dans une fenêtre de capture';

  @override
  String get helpMatchprop => 'Copie les propriétés d\'un objet vers d\'autres';

  @override
  String get helpJoin => 'Joint les lignes, arcs et polylignes connectés';

  @override
  String get helpMove => 'Déplace des objets';

  @override
  String get helpCopy => 'Copie des objets';

  @override
  String get helpRotate => 'Fait pivoter des objets';

  @override
  String get helpScale => 'Met des objets à l\'échelle';

  @override
  String get helpMirror => 'Crée une copie miroir des objets';

  @override
  String get helpOffset => 'Décale des lignes, cercles, arcs et polylignes';

  @override
  String get helpTrim => 'Ajuste des objets à leurs intersections';

  @override
  String get helpExtend =>
      'Prolonge des lignes, arcs et polylignes jusqu\'au contour le plus proche';

  @override
  String get helpFillet =>
      'Arrondit ou rend vif l\'angle entre des lignes, arcs, cercles ou segments de polyligne';

  @override
  String get helpChamfer => 'Biseaute l\'angle entre deux lignes';

  @override
  String get helpBreak => 'Supprime une partie d\'un objet ou le scinde';

  @override
  String get helpExplode =>
      'Décompose les blocs et polylignes en leurs éléments';

  @override
  String get helpArray => 'Copie des objets en rangées et en colonnes';

  @override
  String get helpArraypolar => 'Copie des objets autour d\'un centre';

  @override
  String get helpErase => 'Efface des objets';

  @override
  String get helpUndo => 'Annule la dernière modification';

  @override
  String get helpRedo => 'Rétablit';

  @override
  String get helpZoom => 'Zoom étendu ou fenêtre';

  @override
  String get helpDist => 'Mesure une distance';

  @override
  String get promptFirstPoint => 'Spécifiez le premier point';

  @override
  String get promptNextPoint => 'Spécifiez le point suivant';

  @override
  String get promptStartPoint => 'Spécifiez le point de départ';

  @override
  String get promptCenterPoint => 'Spécifiez le centre';

  @override
  String get promptRadius =>
      'Spécifiez le rayon (saisissez une valeur ou choisissez un point)';

  @override
  String get promptArcStart => 'Spécifiez le point de départ de l\'arc';

  @override
  String get promptArcSecond => 'Spécifiez le deuxième point de l\'arc';

  @override
  String get promptArcEnd => 'Spécifiez l\'extrémité de l\'arc';

  @override
  String get promptFirstCorner => 'Spécifiez le premier coin';

  @override
  String get promptOtherCorner =>
      'Spécifiez l\'autre coin (ou @largeur,hauteur)';

  @override
  String get promptEllipseAxisStart => 'Spécifiez une extrémité de l\'axe';

  @override
  String get promptEllipseAxisEnd => 'Spécifiez l\'autre extrémité de l\'axe';

  @override
  String get promptEllipseCenter => 'Spécifiez le centre de l\'ellipse';

  @override
  String get promptEllipseOther => 'Spécifiez la distance à l\'autre axe';

  @override
  String promptPolygonSides(String count) {
    return 'Entrez le nombre de côtés <$count>';
  }

  @override
  String get promptPolygonCenter => 'Spécifiez le centre du polygone';

  @override
  String get promptPolygonFit =>
      'Inscrit dans le cercle ou circonscrit au cercle ? <Inscrit>';

  @override
  String get promptPolygonEdgeStart =>
      'Spécifiez la première extrémité du côté';

  @override
  String get promptPolygonEdgeEnd => 'Spécifiez la deuxième extrémité du côté';

  @override
  String get promptPoint => 'Spécifiez un point';

  @override
  String get promptTextStart => 'Spécifiez le point de départ du texte';

  @override
  String promptTextHeight(String height) {
    return 'Spécifiez la hauteur <$height>';
  }

  @override
  String get promptTextRotation =>
      'Spécifiez l\'angle de rotation du texte <0>';

  @override
  String promptTextStyle(String name) {
    return 'Entrez le nom du style de texte <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Aucun style de texte ne s’appelle $name';
  }

  @override
  String get promptEnterText => 'Entrez le texte';

  @override
  String get promptAttributeTag =>
      'Entrez l\'étiquette de l\'attribut (son nom, sans espaces)';

  @override
  String get promptAttributeQuestion =>
      'Entrez la question à poser à l\'insertion du bloc, ou appuyez sur Enter pour aucune';

  @override
  String get promptAttributeDefault =>
      'Entrez la valeur par défaut, ou appuyez sur Enter pour aucune';

  @override
  String get promptBlockName => 'Entrez un nom pour le bloc';

  @override
  String promptRedefineBlock(String name) {
    return 'Le bloc \"$name\" existe déjà. Le remplacer partout ? <Non>';
  }

  @override
  String get promptInsertName => 'Entrez le nom du bloc à insérer';

  @override
  String get promptEditBlock => 'Entrez le nom du bloc à modifier';

  @override
  String get promptSyncBlock =>
      'Entrez le nom du bloc dont les références sont à mettre à jour';

  @override
  String get promptInsertionPoint => 'Spécifiez le point d\'insertion';

  @override
  String get promptMtextCorner =>
      'Spécifiez le coin opposé (ou saisissez une largeur)';

  @override
  String get promptMtextNext =>
      'Entrez la ligne suivante (Enter pour terminer)';

  @override
  String get promptSelectObjects => 'Choisissez les objets';

  @override
  String get promptBasePoint => 'Spécifiez le point de base';

  @override
  String get promptSecondPoint => 'Spécifiez le deuxième point';

  @override
  String get promptSecondPointOrEnter =>
      'Spécifiez le deuxième point (Enter pour terminer)';

  @override
  String get promptRotationAngle => 'Spécifiez l\'angle de rotation';

  @override
  String get promptScaleFactor => 'Spécifiez le facteur d\'échelle';

  @override
  String get promptMirrorFirst =>
      'Spécifiez le premier point de l\'axe de symétrie';

  @override
  String get promptMirrorSecond =>
      'Spécifiez le second point de l\'axe de symétrie';

  @override
  String get promptEraseSource => 'Effacer les objets source ? <Non>';

  @override
  String get promptOffsetDistance => 'Spécifiez la distance de décalage';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Spécifiez la distance de décalage <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Choisissez l\'objet à décaler (Enter pour terminer)';

  @override
  String get promptOffsetSide => 'Spécifiez un point sur le côté à décaler';

  @override
  String get promptTrimSelect =>
      'Choisissez l\'objet à ajuster (Enter pour terminer)';

  @override
  String get promptExtendSelect =>
      'Choisissez l\'objet à prolonger (Enter pour terminer)';

  @override
  String promptFilletRadius(String radius) {
    return 'Spécifiez le rayon du raccord <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Choisissez le premier objet (rayon $radius)';
  }

  @override
  String get promptFilletSecond => 'Choisissez le deuxième objet';

  @override
  String get promptChamferSecond => 'Choisissez la deuxième ligne';

  @override
  String promptChamferDistance1(String distance) {
    return 'Spécifiez la première distance de chanfrein <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Spécifiez la deuxième distance de chanfrein <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Choisissez la première ligne (distances $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Choisissez l\'objet à couper';

  @override
  String get promptBreakFirst => 'Spécifiez le premier point de coupure';

  @override
  String get promptBreakSecond =>
      'Spécifiez le deuxième point de coupure (@ scinde sans espace)';

  @override
  String get promptArrayRows => 'Entrez le nombre de rangées <1>';

  @override
  String get promptArrayColumns => 'Entrez le nombre de colonnes <4>';

  @override
  String get promptArrayRowGap => 'Spécifiez la distance entre les rangées';

  @override
  String get promptArrayColumnGap => 'Spécifiez la distance entre les colonnes';

  @override
  String get promptPolarCenter => 'Spécifiez le centre du réseau';

  @override
  String get promptPolarCount => 'Entrez le nombre d\'éléments <6>';

  @override
  String get promptPolarAngle => 'Spécifiez l\'angle à décrire <360>';

  @override
  String get promptDimFirst =>
      'Spécifiez l\'origine de la première ligne d\'attache';

  @override
  String get promptDimSecond =>
      'Spécifiez l\'origine de la deuxième ligne d\'attache';

  @override
  String get promptDimLocation =>
      'Spécifiez l\'emplacement de la ligne de cote';

  @override
  String promptHatchPick(String pattern) {
    return 'Cliquez dans une zone à hachurer ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Choisissez des contours fermés, Enter pour hachurer ($pattern)';
  }

  @override
  String get promptStretchFirst =>
      'Spécifiez le premier coin de la fenêtre de capture';

  @override
  String get promptStretchOpposite => 'Spécifiez le coin opposé';

  @override
  String get promptMatchSource => 'Choisissez l\'objet source';

  @override
  String get promptMatchDestination =>
      'Choisissez le ou les objets de destination (Enter pour terminer)';

  @override
  String get keywordClose => 'Clore';

  @override
  String get keywordUndo => 'Annuler';

  @override
  String get keywordYes => 'Oui';

  @override
  String get keywordNo => 'Non';

  @override
  String get keywordRadius => 'Rayon';

  @override
  String get keywordCenter => 'Centre';

  @override
  String get keywordEdge => 'Côté';

  @override
  String get keywordInscribed => 'Inscrit';

  @override
  String get keywordCircumscribed => 'Circonscrit';

  @override
  String get keywordHeight => 'Hauteur';

  @override
  String get keywordDistance => 'Distance';

  @override
  String get keywordFirst => 'Premier point';

  @override
  String get keywordSolid => 'Solide';

  @override
  String get keywordLines => 'Lignes';

  @override
  String get keywordCross => 'Quadrillage';

  @override
  String get noteOffsetNothing =>
      'Il ne reste rien de l\'objet à cette distance.';

  @override
  String get noteNoBoundary => 'Aucun contour dans cette direction.';

  @override
  String get noteNoCuttingEdge => 'L\'objet ne coupe aucune arête de coupe.';

  @override
  String get noteFilletUnsupported =>
      'FILLET s\'applique aux lignes, arcs, cercles et polylignes 2D.';

  @override
  String get noteFilletFailed =>
      'Aucun raccord de ce rayon ne tient à cet endroit.';

  @override
  String get noteChamferFailed =>
      'Les lignes sont parallèles ou trop courtes pour ces distances.';

  @override
  String get noteBreakUnsupported =>
      'BREAK s\'applique aux lignes, arcs, cercles, ellipses et polylignes.';

  @override
  String get noteBreakFailed => 'Rien à couper entre ces points.';

  @override
  String get noteNothingExplodes =>
      'Aucun élément de la sélection ne peut être décomposé.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objets n\'ont pas pu être décomposés.',
      one: '1 objet n\'a pas pu être décomposé.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Les objets sélectionnés n’entourent pas de zone fermée.';

  @override
  String get noteHatchNoArea => 'Aucune zone fermée autour de ce point.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Le contour a $countString ouvertures, la plus large de $size en $point.',
      one: 'Le contour a une ouverture de $size en $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Aucun élément de la sélection ne se raccorde bout à bout.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objets joints en une polyligne.',
      one: '1 objet joint en une polyligne.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Ce nom ne peut pas être celui d\'un bloc.';

  @override
  String noteBlockInItself(String name) {
    return 'Le bloc \"$name\" ne peut pas se contenir lui-même.';
  }

  @override
  String get noteNoBlocks =>
      'Ce dessin n\'a pas de blocs. Créez-en un avec BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Il n\'y a pas de bloc \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString références de bloc mises à jour.',
      one: '1 référence de bloc mise à jour.',
      zero: 'Rien à mettre à jour.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Commande: $name';
  }

  @override
  String get historyCancel => '*Annuler*';

  @override
  String historyUndid(String label) {
    return 'Annulé : $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Commande inconnue \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Entrée non valide \"$input\".';
  }

  @override
  String get undoEdit => 'Modification';

  @override
  String get undoAdd => 'Ajout';

  @override
  String get undoProperties => 'Propriétés';

  @override
  String get undoGripEdit => 'Edition par poignées';

  @override
  String get promptAreaObject => 'Choisissez un objet fermé';

  @override
  String get keywordObject => 'Objet';

  @override
  String noteArea(String area, String perimeter) {
    return 'Aire $area, périmètre $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Aire totale $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Cet objet n’est pas fermé, il n’a donc pas d’aire.';

  @override
  String get helpArea => 'Mesure une aire et son périmètre';

  @override
  String get helpFind => 'Recherche du texte dans le dessin';

  @override
  String get findHint => 'Rechercher du texte';

  @override
  String get findNoMatches => 'Aucun résultat';

  @override
  String get findPrevious => 'Résultat précédent (Shift+Enter)';

  @override
  String get findNext => 'Résultat suivant (Enter)';

  @override
  String get findClose => 'Fermer (Esc)';

  @override
  String get keywordAngle => 'Angle';

  @override
  String get keywordDiameter => 'Diamètre';

  @override
  String get keywordDirection => 'Direction';

  @override
  String get keywordHalfwidth => 'Demi-largeur';

  @override
  String get keywordLength => 'Longueur';

  @override
  String get keywordPoints => 'Points';

  @override
  String get keywordReference => 'Référence';

  @override
  String get keywordSecond => 'Deuxième point';

  @override
  String get keywordWidth => 'Largeur';

  @override
  String get promptCircleFirst => 'Spécifiez le premier point du cercle';

  @override
  String get promptCircleSecond => 'Spécifiez le deuxième point du cercle';

  @override
  String get promptCircleThird => 'Spécifiez le troisième point du cercle';

  @override
  String get promptDiameter =>
      'Spécifiez le diamètre (saisissez une valeur ou choisissez un point)';

  @override
  String get promptDiameterFirst =>
      'Spécifiez la première extrémité du diamètre';

  @override
  String get promptDiameterSecond =>
      'Spécifiez la deuxième extrémité du diamètre';

  @override
  String promptWidthStart(String width) {
    return 'Spécifiez la largeur de départ <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Spécifiez la largeur de fin <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Spécifiez la demi-largeur de départ <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Spécifiez la demi-largeur de fin <$width>';
  }

  @override
  String get promptSegmentLength => 'Spécifiez la longueur du segment';

  @override
  String get promptArcAngle => 'Spécifiez l\'angle inscrit';

  @override
  String get promptArcRadius => 'Spécifiez le rayon de l\'arc';

  @override
  String get promptArcDirection => 'Spécifiez la direction de départ de l\'arc';

  @override
  String get promptChordLength => 'Spécifiez la longueur de la corde';

  @override
  String get promptChordDirection => 'Spécifiez la direction de la corde';

  @override
  String get promptReferenceAngle => 'Spécifiez l\'angle de référence <0>';

  @override
  String get promptReferenceLength => 'Spécifiez la longueur de référence <1>';

  @override
  String get promptNewAngle => 'Spécifiez le nouvel angle';

  @override
  String get promptNewLength => 'Spécifiez la nouvelle longueur';

  @override
  String notePolylineWidth(String width) {
    return 'La largeur de ligne courante est $width';
  }

  @override
  String get keywordAll => 'Tout';

  @override
  String get keywordLast => 'Dernier';

  @override
  String get keywordPrevious => 'Précédent';

  @override
  String get keywordExtents => 'Etendu';

  @override
  String get promptZoom =>
      'Tracez un cadre ou tapez une échelle, par exemple 2x';

  @override
  String get keywordFence => 'Trajet';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Quitter';

  @override
  String get promptStretchPoint => 'Spécifiez le point d\'étirement';

  @override
  String get promptRemoveObjects =>
      'Choisissez les objets à retirer de la sélection';

  @override
  String get commandLengthen => 'Modifier la longueur';

  @override
  String get commandDivide => 'Diviser';

  @override
  String get commandMeasure => 'Mesurer';

  @override
  String get commandAlign => 'Aligner';

  @override
  String get helpLengthen =>
      'Modifier la longueur de lignes, arcs et polylignes';

  @override
  String get helpDivide =>
      'Placer des points entre les parties égales d\'un objet';

  @override
  String get helpMeasure =>
      'Placer des points à intervalles égaux le long d\'un objet';

  @override
  String get helpAlign =>
      'Déplacer et tourner des objets pour les aligner sur des points';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamique';

  @override
  String get keywordPercent => 'Pourcentage';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Choisissez comment modifier la longueur, ou un objet pour la voir';

  @override
  String get promptLengthenSelect =>
      'Choisissez l\'objet à modifier (Enter pour terminer)';

  @override
  String get promptLengthenEnd => 'Spécifiez la nouvelle extrémité';

  @override
  String get promptLengthenDelta => 'Entrez la différence de longueur';

  @override
  String get promptLengthenDeltaAngle => 'Entrez la différence d\'angle';

  @override
  String get promptLengthenPercent =>
      'Entrez le pourcentage de la longueur actuelle';

  @override
  String get promptLengthenTotal => 'Entrez la longueur totale';

  @override
  String get promptLengthenTotalAngle => 'Entrez l\'angle total';

  @override
  String noteLength(String length) {
    return 'Longueur $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Longueur $length, angle inscrit $angle';
  }

  @override
  String get noteLengthenFailed => 'L\'objet ne peut pas avoir cette longueur';

  @override
  String get noteLengthenUnsupported =>
      'Seuls les lignes, arcs et polylignes ouvertes peuvent être allongés';

  @override
  String get noteLengthenArcsOnly =>
      'Seuls les arcs peuvent être allongés par angle';

  @override
  String get promptDivideSelect => 'Choisissez l\'objet à diviser';

  @override
  String get promptDivideCount => 'Entrez le nombre de segments';

  @override
  String get promptMeasureSelect => 'Choisissez l\'objet à mesurer';

  @override
  String get promptMeasureStep => 'Entrez la longueur du segment';

  @override
  String get noteDivideUnsupported =>
      'Impossible de placer des points le long de cet objet';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Points ajoutés : $countString';
  }

  @override
  String get promptAlignFrom1 => 'Spécifiez le premier point source';

  @override
  String get promptAlignTo1 => 'Spécifiez le premier point de destination';

  @override
  String get promptAlignFrom2 =>
      'Spécifiez le deuxième point source (Enter pour déplacer seulement)';

  @override
  String get promptAlignTo2 => 'Spécifiez le deuxième point de destination';

  @override
  String get promptAlignFrom3 =>
      'Spécifiez le troisième point source (Enter pour continuer)';

  @override
  String get promptAlignTo3 => 'Spécifiez le troisième point de destination';

  @override
  String get promptAlignScale =>
      'Mettre les objets à l\'échelle des points d\'alignement ? <Non>';

  @override
  String get helpMview =>
      'Afficher le modèle sur une présentation, dans une fenêtre';

  @override
  String get keywordFit => 'Ajuster';

  @override
  String get noteViewportOnLayout =>
      'Les fenêtres se placent sur une présentation. Ouvrez d’abord une présentation.';

  @override
  String get commandSelectSimilar => 'Sélectionner les objets similaires';

  @override
  String get commandIsolateObjects => 'Isoler les objets';

  @override
  String get commandHideObjects => 'Masquer les objets';

  @override
  String get commandShowHidden => 'Afficher les objets masqués';

  @override
  String get helpSelectSimilar =>
      'Sélectionner les objets semblables à ceux choisis';

  @override
  String get helpIsolateObjects => 'Tout masquer sauf les objets choisis';

  @override
  String get helpLayiso => 'Afficher uniquement les calques des objets choisis';

  @override
  String get helpLayuniso =>
      'Rétablir les calques masqués ou verrouillés par LAYISO';

  @override
  String get helpLayoff => 'Désactiver les calques des objets choisis';

  @override
  String get keywordSettings => 'Paramètres';

  @override
  String get keywordOff => 'Désactiver';

  @override
  String promptSimilarBy(String properties) {
    return 'Même type et : $properties';
  }

  @override
  String get promptLayisoOthers => 'Autres calques';

  @override
  String get noteNothingHidden => 'Aucun objet masqué';

  @override
  String get noteNoIsolatedLayers => 'Aucun calque à rétablir';

  @override
  String get keywordLayer => 'Calque';

  @override
  String get keywordColor => 'Couleur';

  @override
  String get keywordLinetype => 'Type de ligne';

  @override
  String get keywordLineweight => 'Epaisseur de ligne';

  @override
  String get keywordName => 'Nom';

  @override
  String get keywordLock => 'Verrouiller';

  @override
  String get commandDonut => 'Anneau';

  @override
  String get helpSpline => 'Courbe lisse passant par des points';

  @override
  String get helpXline => 'Droite de construction sans extrémités';

  @override
  String get helpRay => 'Ligne qui part d\'un point sans fin';

  @override
  String get helpDonut => 'Anneau ou disque plein';

  @override
  String get helpList =>
      'Afficher le calque, la position et la taille d\'objets';

  @override
  String get helpId => 'Afficher les coordonnées d\'un point';

  @override
  String get helpCal => 'Effectuer un calcul';

  @override
  String get promptExpression => 'Entrez un calcul';

  @override
  String get keywordHorizontal => 'Horizontale';

  @override
  String get keywordVertical => 'Verticale';

  @override
  String get keywordBisect => 'Bissectrice';

  @override
  String get keywordThrough => 'Par un point';

  @override
  String get keywordMethod => 'Méthode';

  @override
  String get keywordFitPoints => 'Lissage';

  @override
  String get keywordControl => 'Contrôle';

  @override
  String get promptThroughPoint => 'Spécifiez le point de passage';

  @override
  String get promptXlineAngle => 'Entrez l\'angle de la ligne <0>';

  @override
  String get promptSelectLine => 'Choisissez une ligne droite';

  @override
  String get promptAngleVertex => 'Spécifiez le sommet de l\'angle';

  @override
  String get promptAngleStart => 'Spécifiez le point de départ de l\'angle';

  @override
  String get promptAngleEnd => 'Spécifiez l\'extrémité de l\'angle';

  @override
  String get promptOffsetOrThrough =>
      'Spécifiez la distance de décalage <Par un point>';

  @override
  String get noteNotALine => 'Cet objet n\'est pas une ligne droite';

  @override
  String get promptSplineMethod =>
      'Tracer par des points de lissage ou des sommets de contrôle ?';

  @override
  String get promptFirstControlPoint =>
      'Spécifiez le premier sommet de contrôle';

  @override
  String get promptNextControlPoint =>
      'Spécifiez le sommet de contrôle suivant';

  @override
  String get promptStartTangent =>
      'Spécifiez la tangente de départ (Enter pour une fin naturelle)';

  @override
  String get promptEndTangent =>
      'Spécifiez la tangente de fin (Enter pour une fin naturelle)';

  @override
  String promptDonutInner(String diameter) {
    return 'Spécifiez le diamètre intérieur <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Spécifiez le diamètre extérieur <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Spécifiez le centre de l\'anneau (Enter pour terminer)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objets : $countString, longueur totale $length';
  }

  @override
  String get helpDimradius => 'Rayon d\'un cercle ou d\'un arc';

  @override
  String get helpDimdiameter => 'Diamètre d\'un cercle ou d\'un arc';

  @override
  String get helpDimangular =>
      'Angle entre des lignes, d\'un arc ou à un sommet';

  @override
  String get helpDimordinate => 'Coordonnée X ou Y d\'un point';

  @override
  String get helpDimcontinue => 'Cotes à la suite de la dernière';

  @override
  String get helpDimbaseline => 'Cotes de même origine que la dernière';

  @override
  String get keywordAligned => 'Alignée';

  @override
  String get keywordAngular => 'Angulaire';

  @override
  String get keywordOrdinate => 'Ordonnée';

  @override
  String get keywordContinue => 'Continue';

  @override
  String get keywordBaseline => 'Ligne de base';

  @override
  String get keywordSelect => 'Sélectionner';

  @override
  String get keywordXdatum => 'Coordonnée X';

  @override
  String get keywordYdatum => 'Coordonnée Y';

  @override
  String get promptDimArc => 'Sélectionnez un arc ou un cercle';

  @override
  String get promptDimAngle =>
      'Sélectionnez un arc, un cercle ou une ligne (Entrée pour indiquer un sommet)';

  @override
  String get promptDimSecondLine => 'Sélectionnez la deuxième ligne';

  @override
  String get promptDimVertex => 'Spécifiez le sommet de l\'angle';

  @override
  String get promptDimAngleFirst =>
      'Spécifiez la première extrémité de l\'angle';

  @override
  String get promptDimAngleSecond =>
      'Spécifiez la deuxième extrémité de l\'angle';

  @override
  String get promptDimArcLocation =>
      'Spécifiez l\'emplacement de l\'arc de cote';

  @override
  String get promptDimFeature => 'Spécifiez le point à coter';

  @override
  String get promptDimLeaderEnd =>
      'Spécifiez l\'extrémité de la ligne de repère';

  @override
  String get promptDimSelect =>
      'Sélectionnez la cote à poursuivre, près de l\'extrémité à utiliser';

  @override
  String get noteDimArc => 'Choisissez un arc ou un cercle.';

  @override
  String get noteDimAngle => 'Choisissez un arc, un cercle ou une ligne.';

  @override
  String get noteDimLine => 'Choisissez une ligne.';

  @override
  String get noteDimParallel =>
      'Ces lignes sont parallèles : il n\'y a pas d\'angle entre elles.';

  @override
  String get noteDimNone => 'Il n\'y a pas encore de cote à poursuivre.';

  @override
  String get noteDimContinue =>
      'Les cotes de rayon et de diamètre ne peuvent pas être poursuivies.';

  @override
  String get commandPedit => 'Modifier la polyligne';

  @override
  String get helpPedit =>
      'Modifier une polyligne : joindre, largeur, sommets, courbes';

  @override
  String get keywordOpen => 'Ouvrir';

  @override
  String get keywordDecurve => 'Redresser';

  @override
  String get keywordReverse => 'Inverser';

  @override
  String get keywordAddVertex => 'Ajouter un sommet';

  @override
  String get keywordRemoveVertex => 'Supprimer un sommet';

  @override
  String get keywordMultiple => 'Multiple';

  @override
  String get promptPedit => 'Choisissez une polyligne, une ligne ou un arc';

  @override
  String get promptPeditOption =>
      'Choisissez la modification (Enter pour terminer)';

  @override
  String get promptPeditWidth =>
      'Spécifiez la nouvelle largeur de tous les segments';

  @override
  String get promptAddVertex =>
      'Cliquez sur la polyligne où ajouter un sommet (Enter pour finir)';

  @override
  String get promptPlaceVertex => 'Spécifiez l\'emplacement du nouveau sommet';

  @override
  String get promptRemoveVertex =>
      'Cliquez sur un sommet à supprimer (Enter pour finir)';

  @override
  String get notePeditUnsupported =>
      'Seuls les polylignes, lignes et arcs peuvent être modifiés ainsi';

  @override
  String get notePeditNoCurve => 'Une courbe demande au moins trois points';

  @override
  String get noteVertexNeeded => 'La polyligne a besoin des sommets restants';

  @override
  String get osnapTangent => 'Tangente';

  @override
  String get osnapNone => 'Aucun';

  @override
  String noteNoSnap(String snap) {
    return 'Introuvable ici : $snap';
  }

  @override
  String get noteHeightIgnored => 'La valeur Z a été ignorée';

  @override
  String get helpMspace =>
      'Travailler sur le modèle dans une fenêtre de la présentation';

  @override
  String get helpPspace => 'Revenir d’une fenêtre à la présentation';

  @override
  String get noteNoViewport =>
      'Cette présentation n’a pas de fenêtre où travailler. Dessinez-en une avec MVIEW.';

  @override
  String get freezeInViewport => 'Geler dans cette fenêtre';

  @override
  String get thawInViewport => 'Libérer dans cette fenêtre';

  @override
  String get keywordStyle => 'Style';

  @override
  String get newLayout => 'Nouvelle présentation';

  @override
  String get copyLayout => 'Copier la présentation';

  @override
  String get renameLayout => 'Renommer la présentation';

  @override
  String get deleteLayout => 'Supprimer la présentation';

  @override
  String get pageSetup => 'Mise en page';

  @override
  String get layoutMenu => 'Options de la présentation';

  @override
  String get layoutNameTaken => 'Une présentation porte déjà ce nom';

  @override
  String get layoutNameInvalid =>
      'Un nom ne peut pas dépasser 255 caractères ni contenir < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Nuage de révision';

  @override
  String get commandOverkill => 'Supprimer les doublons';

  @override
  String get commandPurge => 'Purger';

  @override
  String get helpCloud => 'Nuage de révision autour d\'un changement';

  @override
  String get helpOverkill => 'Supprimer les objets en double et superposés';

  @override
  String get helpPurge => 'Supprimer les blocs, calques et styles inutilisés';

  @override
  String get keywordArcLength => 'Longueur d\'arc';

  @override
  String get keywordRectangular => 'Rectangulaire';

  @override
  String get keywordPolygonal => 'Polygonal';

  @override
  String get keywordBlocks => 'Blocs';

  @override
  String get keywordLayers => 'Calques';

  @override
  String get keywordLinetypes => 'Types de ligne';

  @override
  String get keywordTextStyles => 'Styles de texte';

  @override
  String get keywordDimStyles => 'Styles de cote';

  @override
  String promptCloudArc(String length) {
    return 'Spécifiez la longueur d\'arc <$length>';
  }

  @override
  String get promptCloudObject => 'Choisissez l\'objet à transformer en nuage';

  @override
  String get promptPurge => 'Choisissez quoi supprimer (Enter pour terminer)';

  @override
  String get noteCloudUnsupported => 'Cet objet ne peut pas devenir un nuage';

  @override
  String get noteNoDuplicates => 'Aucun objet en double ou superposé';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Doublons supprimés : $duplicatesString, joints à d\'autres : $joinedString';
  }

  @override
  String get noteNothingUnused => 'Rien d\'inutilisé à supprimer';

  @override
  String noteUnused(String list) {
    return 'Inutilisés : $list';
  }

  @override
  String notePurged(String list) {
    return 'Supprimés : $list';
  }

  @override
  String get promptBlocksAlong => 'Aligner les blocs sur l\'objet ? <Oui>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocs ajoutés : $countString';
  }

  @override
  String get commandClipViewport => 'Délimiter la fenêtre';

  @override
  String get helpVpclip => 'Donner une autre forme à une fenêtre';

  @override
  String get promptViewport => 'Sélectionnez une fenêtre';

  @override
  String get promptViewportShape =>
      'Sélectionnez un objet fermé comme contour de la fenêtre';

  @override
  String get noteViewportShape =>
      'Une fenêtre peut prendre la forme d\'une polyligne fermée, d\'un cercle, d\'une ellipse ou d\'une spline fermée à plat sur la feuille.';

  @override
  String get keywordDelete => 'Supprimer';

  @override
  String get promptLeaderStart => 'Spécifiez ce que la flèche désigne';

  @override
  String get promptLeaderNext =>
      'Spécifiez le point suivant (Entrée pour saisir la note)';

  @override
  String get promptLeaderText => 'Saisissez la note (Entrée pour aucune)';

  @override
  String get helpLeader => 'Flèche avec une note';

  @override
  String get promptPolyline2d => 'Choisissez une polyligne 2D';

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

    return 'Coins modifiés : $doneString, laissés tels quels : $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER s\'applique aux lignes et à deux segments d\'une même polyligne 2D.';

  @override
  String get keywordArea => 'Aire';

  @override
  String get keywordDimensions => 'Dimensions';

  @override
  String promptLineWidth(String width) {
    return 'Spécifiez la largeur de ligne <$width>';
  }

  @override
  String get promptRectArea => 'Entrez l\'aire du rectangle';

  @override
  String get promptRectWidth => 'Spécifiez la largeur du rectangle';

  @override
  String get promptRectHeight => 'Spécifiez la hauteur du rectangle';

  @override
  String get promptRectSide => 'Cliquez du côté du coin où placer le rectangle';

  @override
  String get keywordTwoTangents => '2 tangentes, rayon';

  @override
  String get keywordThreeTangents => '3 tangentes';

  @override
  String get promptTangentFirst =>
      'Choisissez le premier objet que touche le cercle';

  @override
  String get promptTangentSecond =>
      'Choisissez le deuxième objet que touche le cercle';

  @override
  String get promptTangentThird =>
      'Choisissez le troisième objet que touche le cercle';

  @override
  String promptTangentRadius(String radius) {
    return 'Spécifiez le rayon du cercle <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Un cercle peut toucher des lignes, arcs, cercles et polylignes 2D.';

  @override
  String get noteNoTangentCircle =>
      'Aucun cercle de ce type ne touche ces objets.';

  @override
  String get commandExtrude => 'Extrusion';

  @override
  String get commandRevolve => 'Révolution';

  @override
  String get commandSweep => 'Balayage';

  @override
  String get commandLoft => 'Lissage';

  @override
  String get helpExtrude => 'Créer un solide en élevant un contour';

  @override
  String get helpRevolve =>
      'Créer un solide en faisant tourner un contour autour d\'un axe';

  @override
  String get helpSweep =>
      'Créer un solide en déplaçant un contour le long d\'une trajectoire';

  @override
  String get helpLoft => 'Créer un solide entre des contours superposés';

  @override
  String get keywordTaper => 'Dépouille';

  @override
  String promptExtrudeHeight(String height) {
    return 'Spécifiez la hauteur d\'extrusion <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Spécifiez l\'angle de dépouille <$angle>';
  }

  @override
  String get promptAxisStart => 'Spécifiez le début de l\'axe';

  @override
  String get promptAxisEnd => 'Spécifiez la fin de l\'axe';

  @override
  String get promptAxisObject => 'Choisissez une ligne comme axe';

  @override
  String promptRevolveAngle(String angle) {
    return 'Spécifiez l\'angle de révolution <$angle>';
  }

  @override
  String get promptSweepPath => 'Choisissez la trajectoire de balayage';

  @override
  String get notePathUnsupported =>
      'Une trajectoire peut être une ligne, une courbe, une hélice ou une polyligne 2D. Les polylignes 3D et les lignes inclinées ne fonctionnent pas encore.';

  @override
  String get promptLoftSection =>
      'Choisissez des contours fermés de bas en haut (Entrée pour terminer)';

  @override
  String get promptLoftTip => 'Spécifiez le point où se termine le solide';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Spécifiez la hauteur du contour $number au-dessus du précédent <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Il faut un contour fermé : un cercle, une polyligne fermée, ou des lignes et arcs qui se rejoignent.';

  @override
  String noteSolidFailed(String reason) {
    return 'Impossible de créer le solide : $reason';
  }

  @override
  String get commandUnion => 'Union';

  @override
  String get commandSubtract => 'Soustraction';

  @override
  String get commandIntersect => 'Intersection';

  @override
  String get helpUnion => 'Réunir des solides en un seul';

  @override
  String get helpSubtract => 'Retirer des solides à d\'autres';

  @override
  String get helpIntersect => 'Ne garder que ce que les solides ont en commun';

  @override
  String get promptSolidsToCombine =>
      'Choisissez les solides à combiner (Entrée pour terminer)';

  @override
  String get promptSolidsToCutAway =>
      'Choisissez les solides à retirer (Entrée pour terminer)';

  @override
  String get noteNeedsSolids => 'Pas assez de solides sélectionnés.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ignorés : $countString. Les pièces de tôlerie, les pièces inversées ou étirées et les autres objets ne peuvent pas être combinés.';
  }

  @override
  String get noteSeenFromEdge =>
      'Tournez un peu la vue : le plan de dessin est vu par la tranche';

  @override
  String get showAllLayers => 'Afficher tous les calques';

  @override
  String get hideAllLayers => 'Masquer tous les calques';

  @override
  String get promptPartsToCutFrom =>
      'Sélectionnez les solides ou une pièce de tôlerie à découper (Entrée pour terminer)';

  @override
  String get noteSheetAlone =>
      'La tôlerie se découpe une pièce à la fois. Les autres pièces ont été ignorées.';

  @override
  String get commandScanAlign => 'Aligner le scan';

  @override
  String get helpScanAlign =>
      'Mettre un scan 3D de niveau, d’équerre et à zéro';

  @override
  String get promptScanLevel =>
      'Cliquez sur le sol ou une autre surface à mettre de niveau, ou appuyez sur Entrée pour passer';

  @override
  String get promptScanSquare =>
      'Cliquez sur un mur ou un côté à mettre d’équerre avec X et Y, ou appuyez sur Entrée pour passer';

  @override
  String get promptScanZero =>
      'Cliquez sur le point à placer en X 0, Y 0, ou appuyez sur Entrée pour terminer';

  @override
  String get promptScanLooking => 'Recherche du sol et des murs…';

  @override
  String get keywordAutomatic => 'Automatique';

  @override
  String get noteNeedsScan => 'Cliquez sur un scan 3D, dans la vue 3D';

  @override
  String get noteScanNotFlat => 'Aucune surface plane trouvée à cet endroit';

  @override
  String get noteScanNotUpright =>
      'Cette surface est horizontale. Cliquez sur quelque chose de vertical.';

  @override
  String measureGap(String length) {
    return 'Entre les surfaces $length';
  }

  @override
  String get helpMove3d =>
      'Déplacer des objets dans toutes les directions, y compris vers le haut et le bas';

  @override
  String get helpRotate3d =>
      'Faire tourner des objets autour d\'un axe passant par un point';

  @override
  String get helpRotateAxis =>
      'Faire tourner des objets autour d\'une droite quelconque de l\'espace';

  @override
  String get helpScale3d =>
      'Mettre des objets à l\'échelle par rapport à un point de l\'espace';

  @override
  String get helpMirror3d =>
      'Créer le symétrique d\'objets par rapport à un plan quelconque';

  @override
  String get helpArray3d =>
      'Copier des objets en rangées, colonnes et niveaux, ou autour d\'un axe';

  @override
  String get promptAxisThrough => 'Spécifiez un point sur l\'axe';

  @override
  String get promptAxisCurve => 'Sélectionnez une ligne, un cercle ou un arc';

  @override
  String get promptAxisDirection => 'Spécifiez la direction de l\'axe';

  @override
  String get promptAngleOrStart =>
      'Spécifiez l\'angle de rotation ou le point de départ';

  @override
  String get promptPlaneFirst =>
      'Spécifiez le premier point du plan de symétrie';

  @override
  String get promptPlaneSecond =>
      'Spécifiez le deuxième point du plan de symétrie';

  @override
  String get promptPlaneThird =>
      'Spécifiez le troisième point du plan de symétrie';

  @override
  String get promptPlaneThrough => 'Spécifiez un point du plan';

  @override
  String get promptPlaneFacing =>
      'Spécifiez un point vers lequel le plan est orienté';

  @override
  String get promptPlaneObject =>
      'Sélectionnez un cercle, un arc, une polyligne plane ou une face';

  @override
  String get promptArrayType => 'Spécifiez le type de réseau';

  @override
  String get promptArrayLevels => 'Entrez le nombre de niveaux <1>';

  @override
  String get promptArrayLevelGap => 'Spécifiez la distance entre les niveaux';

  @override
  String get promptArrayTurn => 'Faire pivoter les copies ?';

  @override
  String get noteNoAxis => 'Cet objet n\'a pas d\'axe';

  @override
  String get noteNoPlane => 'Cet objet n\'est pas plan';

  @override
  String get keywordXaxis => 'Axe X';

  @override
  String get keywordYaxis => 'Axe Y';

  @override
  String get keywordZaxis => 'Axe Z';

  @override
  String get keywordFree => 'Libre';

  @override
  String get keywordView => 'Vue';

  @override
  String get keywordPolar => 'Polaire';

  @override
  String get commandScanSlice => 'Couper le scan';

  @override
  String get helpScanSlice => 'Couper un scan 3D en lignes, arcs et cercles';

  @override
  String get promptScanSlice =>
      'Cliquez sur le scan à la hauteur de coupe, ou tapez la hauteur';

  @override
  String get promptScanSliceFrom =>
      'Cliquez sur un point par lequel passe la coupe verticale';

  @override
  String get promptScanSliceTo =>
      'Cliquez sur un second point pour la coupe verticale';

  @override
  String get promptScanThickness =>
      'Tapez l’épaisseur de la tranche de points, ou appuyez sur Entrée pour automatique';

  @override
  String get promptScanCutting => 'Recherche des lignes et des arcs…';

  @override
  String get keywordUpright => 'Verticale';

  @override
  String get keywordLevel => 'Horizontale';

  @override
  String get keywordThickness => 'Épaisseur';

  @override
  String get noteScanNothingCut =>
      'Aucune ligne trouvée à cet endroit. Essayez une autre hauteur ou un autre endroit.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contours dessinés',
      one: '1 contour dessiné',
    );
    return '$_temp0 sur le calque Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Les pièces de tôlerie ne sont pas mises à l\'échelle : modifiez plutôt leurs cotes';

  @override
  String get noteDimUnsure =>
      'Cette vue ne permet pas de connaître la taille réelle entre ces points, la cote affiche donc un point d\'interrogation rouge. Choisissez des points sur des arêtes de la pièce, ou une vue qui la montre bien de face.';

  @override
  String get noteDimAtAngle =>
      'Cette vue est inclinée : la cote est celle de la feuille. Choisissez les deux points sur des arêtes du modèle pour obtenir la vraie dimension.';

  @override
  String get commandHelix => 'Hélice';

  @override
  String get helpHelix =>
      'Dessiner une hélice, pour y balayer un ressort ou un filetage';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Spécifiez le rayon supérieur <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Spécifiez le diamètre supérieur <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Spécifiez la hauteur de l’hélice <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Spécifiez le nombre de tours <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Spécifiez la hauteur de chaque tour <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Une hélice peut avoir jusqu’à 500 tours.';

  @override
  String get keywordTurns => 'Tours';

  @override
  String get keywordPitch => 'Pas';

  @override
  String get keywordLeftHand => 'À gauche';

  @override
  String get keywordRightHand => 'À droite';

  @override
  String get noteFitsRefuse =>
      'Les ajustements ne le permettent pas : rien n\'a été déplacé';

  @override
  String get noteFitsShort =>
      'Les ajustements l\'ont empêché d\'aller jusque-là';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pièces ajustées déplacées avec : $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pièces ayant perdu leurs ajustements : $countString';
  }

  @override
  String get commandViewportSettings => 'Réglages de la fenêtre';

  @override
  String get helpVpset => 'Nom, échelle, vue et verrouillage d\'une fenêtre';

  @override
  String get promptViewportSetting => 'Que modifier';

  @override
  String get promptViewportName => 'Nom de la fenêtre';

  @override
  String get promptViewportScale => 'Échelle, par exemple 1:50';

  @override
  String get promptViewportView => 'D\'où regarder';

  @override
  String get noteViewportLocked =>
      'La fenêtre est verrouillée. Déverrouillez-la pour changer son échelle ou sa vue.';

  @override
  String get keywordOn => 'Activer';

  @override
  String get keywordUnlock => 'Déverrouiller';

  @override
  String get viewCurrent => 'Vue 3D actuelle';

  @override
  String get viewTop => 'Dessus';

  @override
  String get viewBottom => 'Dessous';

  @override
  String get viewFront => 'Face';

  @override
  String get viewBack => 'Arrière';

  @override
  String get viewLeft => 'Gauche';

  @override
  String get viewRight => 'Droite';

  @override
  String get viewSouthwest => 'Isométrique sud-ouest';

  @override
  String get viewSoutheast => 'Isométrique sud-est';

  @override
  String get viewNortheast => 'Isométrique nord-est';

  @override
  String get viewNorthwest => 'Isométrique nord-ouest';

  @override
  String get commandViewBase => 'Vue 2D';

  @override
  String get commandViewProj => 'Vue projetée';

  @override
  String get commandFlatshot => 'Lignes à plat';

  @override
  String get helpViewBase =>
      'Dessiner des pièces 3D d’un côté, puis les côtés voisins';

  @override
  String get helpViewProj => 'Dessiner les côtés voisins d’une vue 2D';

  @override
  String get helpFlatshot =>
      'Dessiner les pièces 3D telles qu’on les voit, en simples lignes';

  @override
  String get promptSelectParts =>
      'Choisissez des pièces 3D, ou appuyez sur Entrée pour tout le modèle';

  @override
  String get promptViewSide => 'Choisissez le côté à regarder';

  @override
  String promptViewScale(String scale) {
    return 'Spécifiez l’échelle de la vue, par exemple 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Choisissez une vue 2D';

  @override
  String get promptViewPosition => 'Spécifiez la position de la vue';

  @override
  String get promptProjectedView =>
      'Spécifiez la position d’une vue projetée, ou appuyez sur Entrée pour terminer';

  @override
  String get noteNoParts => 'Il n’y a aucune pièce 3D à dessiner';

  @override
  String get noteHiddenLinesOn => 'Les lignes cachées seront affichées';

  @override
  String get noteHiddenLinesOff => 'Les lignes cachées ne seront pas affichées';

  @override
  String get noteTangentLinesOn => 'Les lignes tangentes seront affichées';

  @override
  String get noteTangentLinesOff =>
      'Les lignes tangentes ne seront pas affichées';

  @override
  String noteNotAScale(String text) {
    return '$text n’est pas une échelle';
  }

  @override
  String get keywordOrientation => 'Orientation';

  @override
  String get keywordHidden => 'Lignes cachées';

  @override
  String get keywordTangent => 'Lignes tangentes';

  @override
  String get keywordThirdAngle => 'Troisième dièdre';

  @override
  String get keywordFirstAngle => 'Premier dièdre';

  @override
  String get keywordSwIso => 'Isométrique sud-ouest';

  @override
  String get keywordSeIso => 'Isométrique sud-est';

  @override
  String get keywordNeIso => 'Isométrique nord-est';

  @override
  String get keywordNwIso => 'Isométrique nord-ouest';

  @override
  String get promptExtrudeFrom =>
      'Spécifiez un point, puis le décalage latéral de l’autre extrémité';

  @override
  String get promptExtrudeTo =>
      'Spécifiez où va l’autre extrémité depuis ce point';

  @override
  String get promptExtrudePath =>
      'Sélectionnez une ligne inclinée ou une courbe à suivre';

  @override
  String get keywordPath => 'Trajectoire';

  @override
  String get keywordSmooth => 'Lisse';

  @override
  String get keywordStraight => 'Droit';

  @override
  String get keywordNormal => 'Extrémités perpendiculaires';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count cotes de présentations ne correspondent plus au modèle. Elles sont marquées en rouge : faites glisser leurs extrémités au bon endroit.',
      one: '1 cote d\'une présentation ne correspond plus au modèle. Elle est marquée en rouge : faites glisser ses extrémités au bon endroit.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Vue en coupe';

  @override
  String get helpViewSection =>
      'Couper les pièces le long d’une ligne sur une vue 2D';

  @override
  String get promptSectionStart => 'Spécifiez le début de la ligne de coupe';

  @override
  String get promptSectionNext =>
      'Spécifiez le point suivant de la ligne de coupe';

  @override
  String get promptSectionMiddle =>
      'Spécifiez où la coupe s’arrête, au milieu des pièces';

  @override
  String get promptSectionPosition =>
      'Spécifiez la position de la vue en coupe';

  @override
  String get keywordFullSection => 'Coupe complète';

  @override
  String get keywordHalfSection => 'Demi-coupe';

  @override
  String get keywordSteppedSection => 'Coupe brisée';

  @override
  String get commandScanFit => 'Ajuster une pièce au scan';

  @override
  String get helpScanFit =>
      'Ajuster une pièce de tôlerie modifiable à son scan 3D';

  @override
  String get commandScanCompare => 'Comparer le scan aux pièces';

  @override
  String get helpScanCompare =>
      'Montrer en couleur l\'écart entre un scan 3D et les pièces';

  @override
  String get keywordRound => 'Arrondir';

  @override
  String get keywordOtherside => 'Autre côté';

  @override
  String promptScanFit(String size) {
    return 'Appuyez sur Entrée pour ajuster une pièce de tôlerie au scan, cotes arrondies à $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Cliquez sur le scan auquel ajuster une pièce de tôlerie, cotes arrondies à $size';
  }

  @override
  String get promptScanFitRound =>
      'Tapez à combien arrondir les cotes, ou 0 pour les garder telles que mesurées';

  @override
  String get promptScanFitThickness =>
      'Tapez l\'épaisseur de la tôle, ou appuyez sur Entrée pour la mesurer';

  @override
  String get promptScanFitting =>
      'Recherche des faces planes, des plis et des trous…';

  @override
  String get promptScanComparing =>
      'Mesure de l\'écart entre le scan et les pièces…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Tôle de $thickness d\'épaisseur (mesurée $measured), plis : $bends, trous : $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Tôle de $thickness d\'épaisseur, plis : $bends, trous : $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'La moitié du scan est à moins de $half de la pièce, 95 % à moins de $most';
  }

  @override
  String get noteScanUnproven =>
      'Pas encore éprouvé sur de vrais scans. Vérifiez les cotes sur la vraie pièce avant de fabriquer quoi que ce soit.';

  @override
  String get noteScanSideUnknown =>
      'Le scan ne montre pas de quel côté se trouve la matière. Si c\'est faux, annulez et utilisez « Autre côté ».';

  @override
  String get noteScanOtherSideOn => 'La matière va de l\'autre côté du scan';

  @override
  String get noteScanOtherSideOff => 'La matière va du côté probable du scan';

  @override
  String noteScanLeftOut(int count) {
    return 'Morceaux plans laissés de côté, faute de pli pour les relier : $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Lacunes du scan comblées : $count. Vérifiez qu\'aucune n\'est un trou.';
  }

  @override
  String get noteScanFewEdges =>
      'Les bords de la tôle sont à peine dans le scan, son contour est donc moins sûr';

  @override
  String get noteScanOneSide =>
      'Un seul côté de la tôle est dans le scan, son épaisseur ne peut donc pas être mesurée';

  @override
  String get noteScanNoSheet => 'Aucune tôle plane trouvée dans le scan';

  @override
  String get noteScanNoFit => 'Aucune pièce de tôlerie ne correspond au scan';

  @override
  String get noteScanNoPart => 'Aucune pièce n\'est près du scan';

  @override
  String get scanLegendInside => 'Dedans';

  @override
  String get scanLegendOutside => 'Dehors';

  @override
  String get scanLegendFar => 'Le gris n\'est près d\'aucune pièce';

  @override
  String get commandViewEdit => 'Modifier la vue';

  @override
  String get helpViewEdit => 'Modifier les lignes et l’échelle des vues 2D';

  @override
  String get promptSelectViews => 'Sélectionnez des vues 2D';

  @override
  String get promptEditView =>
      'Choisissez quoi modifier ou appuyez sur Entrée pour terminer';

  @override
  String get noteNoViews =>
      'Il n’y a aucune vue 2D de pièces 3D parmi ces objets';

  @override
  String get noteCenterLinesOn => 'Les axes seront affichés';

  @override
  String get noteCenterLinesOff => 'Les axes ne seront pas affichés';

  @override
  String get keywordCenterLines => 'Axes';

  @override
  String get commandFourViews => 'Quatre vues';

  @override
  String get helpVports =>
      'Vues de face, de dessus, de côté et de coin du modèle dans une présentation';

  @override
  String promptFourViews(String projection) {
    return 'Premier coin des quatre vues ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Il n\'y a rien à montrer dans le modèle, ou pas de place pour les vues.';

  @override
  String get commandAlignViewport => 'Aligner les fenêtres';

  @override
  String get helpVpalign => 'Aligner ce que montre une fenêtre sur une autre';

  @override
  String get promptAlignViewportTo => 'Fenêtre sur laquelle aligner';

  @override
  String get promptAlignViewport => 'Fenêtre à aligner';

  @override
  String get noteViewportsNotInLine =>
      'Ces deux vues n\'ont aucune direction commune pour les aligner.';

  @override
  String get selectLayerObjects => 'Sélectionner ses objets';

  @override
  String get zoomToLayer => 'Zoomer sur le calque';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Rien à afficher ou à sélectionner ici sur le calque $layer.';
  }

  @override
  String get commandLayerCurrent => 'Rendre le calque courant';

  @override
  String get commandToCurrentLayer => 'Déplacer vers le calque courant';

  @override
  String get commandThawLayers => 'Libérer tous les calques';

  @override
  String get commandTurnOnLayers => 'Activer tous les calques';

  @override
  String get promptLayerObject => 'Choisissez un objet du calque';

  @override
  String noteCurrentLayer(String name) {
    return 'Calque courant : $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'Le calque courant ne peut pas être gelé';

  @override
  String get commandViewportLayers => 'Calques de la fenêtre';

  @override
  String get helpVplayer =>
      'Masquer ou recolorer des calques dans une seule fenêtre';

  @override
  String get promptViewportLayers =>
      'Cliquez sur un objet du calque ou saisissez des noms de calques';

  @override
  String promptViewportLayer(String layers) {
    return '$layers dans cette fenêtre';
  }

  @override
  String get promptLayerColor =>
      'Numéro de couleur (1 à 255) ou rouge,vert,bleu';

  @override
  String noteNoSuchLayer(String name) {
    return 'Aucun calque ne s’appelle $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name n’est pas une couleur';
  }

  @override
  String get keywordReset => 'Réinitialiser';

  @override
  String onlyInViewport(String viewport) {
    return 'Seulement dans $viewport';
  }

  @override
  String get colorInViewport => 'Couleur dans cette fenêtre';

  @override
  String get colorAsLayer => 'Comme le calque';

  @override
  String get undoRenameBlock => 'Renommer le bloc';

  @override
  String get undoDeleteBlock => 'Supprimer le bloc';

  @override
  String get selectBlockCopies => 'Sélectionner ses copies';

  @override
  String get zoomToBlockCopies => 'Zoomer sur ses copies';

  @override
  String noteBlockNotHere(String name) {
    return 'Le bloc \"$name\" n\'a ici aucune copie à afficher ou à sélectionner.';
  }

  @override
  String get commandViewDetail => 'Vue de détail';

  @override
  String get helpViewDetail =>
      'Dessiner une partie d’une vue 2D à plus grande échelle';

  @override
  String get promptDetailCenter => 'Spécifiez le centre du détail';

  @override
  String get promptDetailRadius => 'Spécifiez le rayon du détail';

  @override
  String get promptDetailPosition =>
      'Spécifiez la position de la vue de détail';

  @override
  String get commandViewBreak => 'Vue interrompue';

  @override
  String get helpViewBreak => 'Omettre le milieu d’une longue vue 2D';

  @override
  String get promptBreakStart => 'Spécifiez le début de l’interruption';

  @override
  String get promptBreakEnd => 'Spécifiez la fin de l’interruption';

  @override
  String get noteBreakTooShort =>
      'L’interruption est trop courte pour omettre quoi que ce soit';

  @override
  String get keywordRestoreView => 'Rétablir';

  @override
  String get commandViewUpdate => 'Mettre à jour les vues';

  @override
  String get helpViewUpdate =>
      'Redessiner les vues 2D après modification des pièces';

  @override
  String get promptUpdateViews =>
      'Sélectionnez des vues 2D ou appuyez sur Entrée pour toutes';

  @override
  String get noteViewsUpdated => 'Les vues sont à jour';

  @override
  String get noteViewsKept =>
      'Les vues de pièces disparues sont restées telles quelles. Les autres sont à jour.';

  @override
  String get commandRuledShell => 'Coque réglée';

  @override
  String get helpRuledShell =>
      'Plier une tôle entre deux contours, comme pour une gaine';

  @override
  String get keywordInside => 'Intérieur';

  @override
  String get keywordOutside => 'Extérieur';

  @override
  String get promptRuledLower =>
      'Choisissez le contour inférieur, fermé ou ouvert';

  @override
  String get promptRuledUpper => 'Choisissez le contour supérieur';

  @override
  String promptRuledHeight(String distance) {
    return 'Spécifiez la hauteur du contour supérieur au-dessus de l’inférieur <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Spécifiez l’épaisseur de la tôle <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Spécifiez le rayon de pliage intérieur <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Choisissez un cercle, un arc ou une polyligne sans courbes libres.';

  @override
  String get noteRuledMixed =>
      'Les deux contours doivent être fermés, ou les deux ouverts.';

  @override
  String get commandXattach => 'Attacher un dessin';

  @override
  String get commandXref => 'Référence externe';

  @override
  String get helpXref => 'Recharger, détacher ou lier une référence externe';

  @override
  String promptXrefPlace(String name) {
    return 'Spécifiez l’emplacement de $name';
  }

  @override
  String get promptXrefName => 'Entrez le nom de la référence';

  @override
  String promptXrefAction(String name) {
    return 'Que faire de $name ?';
  }

  @override
  String get noteNoXrefs => 'Ce dessin n’affiche aucun autre fichier.';

  @override
  String noteXrefNotRead(String name) {
    return 'Le fichier de $name n’a pas été lu.';
  }

  @override
  String get keywordReload => 'Recharger';

  @override
  String get keywordDetach => 'Détacher';

  @override
  String get keywordBind => 'Lier';

  @override
  String get noteSheetJoinAlone =>
      'Les solides sont joints à une seule pièce de tôlerie à la fois. Les autres pièces ont été laissées de côté.';

  @override
  String get commandPull => 'Pousser et tirer';

  @override
  String get helpPull =>
      'Tirer une face plane d’un solide vers l’extérieur, ou la pousser vers l’intérieur';

  @override
  String get promptPullFace => 'Sélectionnez une face plane d’un solide';

  @override
  String get promptPullDistance =>
      'Indiquez de combien tirer la face, sous zéro pour la pousser';

  @override
  String get notePullFlat =>
      'Seules les faces planes des solides peuvent être tirées.';

  @override
  String get notePullSheet =>
      'Les faces des pièces de tôlerie ne peuvent pas être tirées. Modifiez plutôt la longueur de leurs plis.';

  @override
  String get notePullLinked =>
      'Cette pièce appartient à un autre fichier. Modifiez-la là-bas.';

  @override
  String get notePullNone => 'Il n’y a pas de solide à ce point.';

  @override
  String get commandCutView => 'Vue coupée';

  @override
  String get helpCutView =>
      'Couper la vue 3D par un plan pour voir à l’intérieur';

  @override
  String get promptCutFace =>
      'Cliquez sur une face pour couper le long de celle-ci, ou dans un trou pour couper par son milieu';

  @override
  String get promptCutAt => 'Cliquez ou saisissez où couper';

  @override
  String get noteCutNothing => 'Il n’y a rien à couper en 3D.';

  @override
  String get keywordFlip => 'Inverser';

  @override
  String get commandShell => 'Évider';

  @override
  String get helpShell =>
      'Évider un solide en laissant certaines faces ouvertes';

  @override
  String get promptShellFaces =>
      'Cliquez sur les faces d’un solide à laisser ouvertes';

  @override
  String promptShellWall(String thickness) {
    return 'Cliquez sur d’autres faces à laisser ouvertes, ou saisissez l’épaisseur des parois, négative pour des parois à l’extérieur <$thickness>';
  }

  @override
  String get noteShellOther =>
      'Toutes les faces doivent appartenir au même solide.';

  @override
  String get noteShellSheet =>
      'Les pièces de tôlerie ne peuvent pas être évidées.';

  @override
  String get keywordClosed => 'Fermé';

  @override
  String get commandMaterial => 'Matériau';

  @override
  String get helpMaterial =>
      'Indiquer la matière des pièces, pour leur aspect et leur poids';

  @override
  String get promptMaterialParts => 'Sélectionnez des pièces';

  @override
  String promptMaterialNow(String material) {
    return 'Choisissez un matériau, actuellement $material';
  }

  @override
  String get promptMaterial => 'Choisissez un matériau';

  @override
  String get promptMaterialName => 'Tapez le nom du matériau';

  @override
  String promptMaterialDensity(String density) {
    return 'Tapez sa densité en g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Choisissez la brillance de la surface';

  @override
  String get noteMaterialNone =>
      'Aucun de ces objets n’est une pièce pouvant avoir un matériau.';

  @override
  String get noteMaterialDensity => 'Une densité doit être supérieure à zéro.';

  @override
  String noteMaterialMass(String mass) {
    return 'Poids : $mass kg';
  }

  @override
  String get keywordOther => 'Autre';

  @override
  String get keywordNone => 'Aucun';

  @override
  String get keywordFinish => 'Finition';

  @override
  String get materialSteel => 'Acier';

  @override
  String get materialStainless => 'Acier inoxydable';

  @override
  String get materialGalvanized => 'Acier galvanisé';

  @override
  String get materialPainted => 'Acier peint';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Laiton';

  @override
  String get materialCopper => 'Cuivre';

  @override
  String get materialPlastic => 'Plastique';

  @override
  String get materialRubber => 'Caoutchouc';

  @override
  String get materialWood => 'Bois';

  @override
  String get finishPlain => 'Simple';

  @override
  String get finishMatte => 'Mat';

  @override
  String get finishGlossy => 'Brillant';

  @override
  String get finishBrushed => 'Brossé';

  @override
  String get finishPolished => 'Poli';

  @override
  String get commandLight => 'Lumière';

  @override
  String get helpLight => 'Choisir d’où vient la lumière dans la vue 3D';

  @override
  String get promptLight => 'Cliquez d’où vient la lumière';

  @override
  String promptLightSide(String angle) {
    return 'Tapez de combien elle vient de la droite, en degrés, négatif pour la gauche <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Tapez sa direction dans le plan, en degrés depuis X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Tapez de combien elle vient d’en haut, en degrés <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Tapez sa luminosité, en pour cent <$percent>';
  }

  @override
  String get noteLightNoView => 'Tournez d’abord le dessin en 3D.';

  @override
  String get noteLightBrightness =>
      'La luminosité doit être comprise entre 20 et 300 pour cent.';

  @override
  String get keywordBrightness => 'Luminosité';

  @override
  String get keywordViewer => 'Observateur';

  @override
  String get keywordModel => 'Modèle';
}
