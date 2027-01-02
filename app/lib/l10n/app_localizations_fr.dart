// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Consultez et modifiez des dessins DWG, DXF et DGN';

  @override
  String get openDrawing => 'Ouvrir un dessin';

  @override
  String get newDrawing => 'Nouveau dessin';

  @override
  String get sampleModel => 'Modèle d’exemple';

  @override
  String dropHint(String shortcut) {
    return 'ou déposez un fichier ici · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 et V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Récents';

  @override
  String get clearRecent => 'Effacer';

  @override
  String get removeFromList => 'Retirer de la liste';

  @override
  String get cancel => 'Annuler';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Fermer';

  @override
  String get discardTitle => 'Ignorer les modifications ?';

  @override
  String discardBody(String name) {
    return '$name contient des modifications non enregistrées.';
  }

  @override
  String get discard => 'Ignorer';

  @override
  String overwriteTitle(String name) {
    return 'Remplacer $name ?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Sera supprimé du fichier : $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Sera enregistré sous forme simplifiée : $items';
  }

  @override
  String get overwriteUnreadable =>
      'Certaines parties de ce fichier n\'ont pas pu être lues et seront perdues.';

  @override
  String dgnUnsaved(String items) {
    return 'Modifications impossibles à enregistrer en DGN : $items';
  }

  @override
  String get dgnCheckFile =>
      'L\'enregistrement en DGN est nouveau. Vérifiez le fichier enregistré dans MicroStation avant de vous y fier.';

  @override
  String get saveCopy => 'Enregistrer une copie…';

  @override
  String get overwrite => 'Remplacer';

  @override
  String get untitled => 'Sans titre';

  @override
  String get drawing => 'Dessin';

  @override
  String get dxfFileType => 'Dessin DXF';

  @override
  String get dgnFileType => 'Dessin DGN';

  @override
  String get drawingsFileType => 'Dessins';

  @override
  String couldNotSave(String name, String error) {
    return 'Impossible d\'enregistrer $name : $error';
  }

  @override
  String saved(String name) {
    return '$name enregistré';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Impossible d\'ouvrir le sélecteur de fichiers : $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Impossible de lire $name. Il a peut-être été déplacé ou supprimé.';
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
          'Certaines parties de ce dessin n\'ont pas pu être lues ($countString erreurs). Voir les infos du dessin.',
      one: 'Certaines parties de ce dessin n\'ont pas pu être lues (1 erreur). Voir les infos du dessin.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name : $message';
  }

  @override
  String get notADrawing =>
      'Ce n\'est pas un fichier DWG, DXF, DGN, STEP, IGES, SAT ou PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Impossible de lire $name : $error';
  }

  @override
  String opening(String name) {
    return 'Ouverture de $name…';
  }

  @override
  String get dropToOpen =>
      'Déposez un fichier DWG, DXF, DGN, STEP, IGES, SAT ou PDF pour l\'ouvrir';

  @override
  String get info => 'Infos';

  @override
  String get dismiss => 'Fermer';

  @override
  String repeatCommand(String command) {
    return 'Répéter $command';
  }

  @override
  String get undo => 'Annuler';

  @override
  String undoNamed(String label) {
    return 'Annuler $label';
  }

  @override
  String get redo => 'Rétablir';

  @override
  String redoNamed(String label) {
    return 'Rétablir $label';
  }

  @override
  String get deselectAll => 'Tout désélectionner';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get undoPaste => 'Coller';

  @override
  String get propertiesTab => 'Propriétés';

  @override
  String get layersTab => 'Calques';

  @override
  String get zoomOut => 'Zoom arrière (−)';

  @override
  String get zoomIn => 'Zoom avant (+)';

  @override
  String get zoomExtentsHome => 'Zoom étendu (Home)';

  @override
  String get zoomExtents => 'Zoom étendu';

  @override
  String get zoomSelection => 'Zoom sur la sélection';

  @override
  String get propertiesAndLayers => 'Propriétés et calques';

  @override
  String get fileMenu => 'Fichier';

  @override
  String get openFile => 'Ouvrir…';

  @override
  String get save => 'Enregistrer';

  @override
  String get saveAsDxf => 'Enregistrer en DXF…';

  @override
  String get saveAsDgn => 'Enregistrer en DGN…';

  @override
  String get addShxFonts => 'Ajouter des polices…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString polices ajoutées',
      one: '$countString police ajoutée',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Aucun de ces fichiers n’est une police';

  @override
  String get language => 'Langue';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get toolSelect => 'Sélectionner';

  @override
  String get toolPan => 'Panoramique';

  @override
  String get toolZoomWindow => 'Zoom fenêtre (Z)';

  @override
  String get toolMeasure => 'Mesurer (DI)';

  @override
  String get showLineweights => 'Afficher les épaisseurs de ligne';

  @override
  String get darkBackground => 'Fond sombre';

  @override
  String get backgroundColors => 'Couleurs de fond';

  @override
  String get colorTypedHint =>
      'Choisissez une couleur ou saisissez-en une, comme #F5F0E1 ou 245,240,225. Les dessins et les impressions ne changent pas.';

  @override
  String get colorBlack => 'Noir';

  @override
  String get colorCream => 'Crème';

  @override
  String get displayMenu => 'Affichage';

  @override
  String get drawingInfo => 'Infos du dessin';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Infos du dessin ($countString messages de lecture)',
      one: 'Infos du dessin (1 message de lecture)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Dessiner et modifier';

  @override
  String get paletteDraw => 'Dessiner';

  @override
  String get paletteModify => 'Modifier';

  @override
  String get hintDragZoomBox => 'Tracez un cadre pour zoomer dessus';

  @override
  String get hintMeasureFirstClick =>
      'Cliquez sur le premier point · accrochage aux sommets';

  @override
  String get hintMeasureFirstTap =>
      'Touchez le premier point · accrochage aux sommets';

  @override
  String get hintMeasureSecondClick => 'Cliquez sur le deuxième point';

  @override
  String get hintMeasureSecondTap => 'Touchez le deuxième point';

  @override
  String get doneEsc => 'Terminé (Esc)';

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
      other: '$visibleString/$totalString calques',
      one: '$visibleString/1 calque',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString sélectionné(s)';
  }

  @override
  String get statusGrid => 'GRILLE';

  @override
  String get statusSnap => 'RESOL';

  @override
  String get statusPolar => 'POLAIRE';

  @override
  String get statusOsnap => 'ACCROBJ';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Affichage de la grille (F7)';

  @override
  String get statusSnapTooltip => 'Accrochage à la grille (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Repérage polaire, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Accrochage aux objets (F3)';

  @override
  String get statusOrthoTooltip => 'Mode Ortho (F8)';

  @override
  String get typeACommand => 'Entrez une commande';

  @override
  String get typeAValue => 'Entrez une valeur';

  @override
  String get valueHint => 'Valeur, x,y ou @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Version';

  @override
  String get infoUnits => 'Unités';

  @override
  String get infoModelEntities => 'Entités de l\'espace objet';

  @override
  String get infoLayers => 'Calques';

  @override
  String get infoBlocks => 'Blocs';

  @override
  String get infoLayouts => 'Présentations';

  @override
  String get infoNone => 'Aucune';

  @override
  String get unitsNotSet => 'Non défini';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Pouces',
      'feet': 'Pieds',
      'miles': 'Miles',
      'millimeters': 'Millimètres',
      'centimeters': 'Centimètres',
      'meters': 'Mètres',
      'kilometers': 'Kilomètres',
      'other': 'Sans unité',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Lu sans problème.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Messages de lecture ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…et $countString de plus';
  }

  @override
  String get noSelection => 'Aucune sélection';

  @override
  String get currentLayer => 'Calque courant';

  @override
  String get selectionHelp =>
      'Sélectionnez des objets pour voir et modifier leurs propriétés. Cliquez pour choisir, faites glisser de gauche à droite pour une fenêtre ou de droite à gauche pour une capture.';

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

    return 'Tout ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Général';

  @override
  String get sectionGeometry => 'Géométrie';

  @override
  String get sectionAttributes => 'Attributs';

  @override
  String get propLayer => 'Calque';

  @override
  String get propColor => 'Couleur';

  @override
  String get propLinetype => 'Type de ligne';

  @override
  String get propLineweight => 'Epaisseur de ligne';

  @override
  String get varies => '*VARIE*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Départ X';

  @override
  String get propStartY => 'Départ Y';

  @override
  String get propEndX => 'Fin X';

  @override
  String get propEndY => 'Fin Y';

  @override
  String get propLength => 'Longueur';

  @override
  String get propAngle => 'Angle';

  @override
  String get propCenterX => 'Centre X';

  @override
  String get propCenterY => 'Centre Y';

  @override
  String get propRadius => 'Rayon';

  @override
  String get propDiameter => 'Diamètre';

  @override
  String get propCircumference => 'Circonférence';

  @override
  String get propArea => 'Aire';

  @override
  String get propStartAngle => 'Angle de départ';

  @override
  String get propEndAngle => 'Angle de fin';

  @override
  String get propArcLength => 'Longueur d\'arc';

  @override
  String get propVertices => 'Sommets';

  @override
  String get propClosed => 'Fermée';

  @override
  String get propGlobalWidth => 'Largeur globale';

  @override
  String get propContents => 'Contenu';

  @override
  String get propHeight => 'Hauteur';

  @override
  String get propRotation => 'Rotation';

  @override
  String get propPosition => 'Position';

  @override
  String get propName => 'Nom';

  @override
  String get propScale => 'Echelle';

  @override
  String get propScaleX => 'Echelle X';

  @override
  String get propScaleY => 'Echelle Y';

  @override
  String get propAttribute => 'Attribut';

  @override
  String get propTag => 'Etiquette';

  @override
  String get propPrompt => 'Invite';

  @override
  String get propDefault => 'Valeur par défaut';

  @override
  String get propInvisible => 'Invisible';

  @override
  String get propConstant => 'Constant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Etendue min.';

  @override
  String get propExtentsMax => 'Etendue max.';

  @override
  String get editText => 'Modifier le texte';

  @override
  String get editAttributes => 'Modifier les attributs';

  @override
  String get editDefinition => 'Modifier la définition d\'attribut';

  @override
  String hintEditingBlock(String name) {
    return 'Modification du bloc $name. Les changements apparaissent partout où il est placé.';
  }

  @override
  String get closeBlock => 'Fermer le bloc';

  @override
  String get attributesNeedBlock =>
      'Sélectionnez d\'abord un bloc qui a des attributs.';

  @override
  String get editNeedsText => 'Sélectionnez d\'abord un texte.';

  @override
  String get cut => 'Couper';

  @override
  String get sheetMetal => 'Tôlerie';

  @override
  String get sheetNeedsOutline =>
      'Sélectionnez d\'abord un contour fermé. Les formes fermées à l\'intérieur deviennent des trous.';

  @override
  String get sheetPart => 'Pièce';

  @override
  String get sheetThickness => 'Épaisseur';

  @override
  String get sheetBendRadius => 'Rayon de pliage';

  @override
  String get sheetKFactor => 'Facteur K';

  @override
  String get sheetAddFlange => 'Ajouter un pli tombé';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Pli tombé $numberString';
  }

  @override
  String get sheetDirection => 'Direction';

  @override
  String get sheetUp => 'Haut';

  @override
  String get sheetDown => 'Bas';

  @override
  String get sheetBendOutside => 'Pli à l\'extérieur';

  @override
  String get sheetMaterialOutside => 'Matière à l\'extérieur';

  @override
  String get sheetMaterialInside => 'Matière à l\'intérieur';

  @override
  String get sheetStartInset => 'Retrait au début';

  @override
  String get sheetEndInset => 'Retrait à la fin';

  @override
  String get sheetRelief => 'Grugeage';

  @override
  String get sheetReliefNone => 'Aucun';

  @override
  String get sheetReliefRectangular => 'Rectangulaire';

  @override
  String get sheetReliefRound => 'Arrondi';

  @override
  String get sheetUnbend => 'Déplier';

  @override
  String get sheetFlat => 'À plat';

  @override
  String get sheetFolded => 'Plié';

  @override
  String get sheetFlatPattern => 'Développé';

  @override
  String get sheetFlatSize => 'Taille';

  @override
  String get sheetBendTable => 'Table de pliage';

  @override
  String get sheetAllowance => 'Surlongueur';

  @override
  String get sheetDeduction => 'Perte au pli';

  @override
  String get sheetProblemOverlap =>
      'Des plis se chevauchent dans le développé.';

  @override
  String get sheetProblemHoleOutside => 'Un trou dépasse le bord.';

  @override
  String get sheetProblemHoleNearBend =>
      'Un trou est assez proche d\'un pli pour se déformer.';

  @override
  String get sheetSquared =>
      'Les parois de cette pièce se rejoignent par une coupe en biais dans l’épaisseur de la tôle. Ici, elles sont coupées d’équerre, à la largeur de leur côté intérieur.';

  @override
  String sheetCantMake(String reason) {
    return 'Réalisation impossible : $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Dessus';

  @override
  String get sheetViewFront => 'Face';

  @override
  String get sheetViewRight => 'Droite';

  @override
  String get sheetOpenPart => 'Ouvrir une pièce…';

  @override
  String get sheetPlaceFlat => 'Placer le développé dans le dessin';

  @override
  String get sheetExportStl => 'Exporter la pièce pliée (STL)…';

  @override
  String get sheetPartFileType => 'Pièces de tôlerie';

  @override
  String get exportPdf => 'Exporter en PDF…';

  @override
  String get print => 'Imprimer…';

  @override
  String get exportPdfTitle => 'Exporter en PDF';

  @override
  String get printTitle => 'Imprimer';

  @override
  String get exportButton => 'Exporter';

  @override
  String get printPreview => 'Aperçu';

  @override
  String get pdfSheets => 'Feuilles';

  @override
  String get pdfPaper => 'Format de papier';

  @override
  String get pdfPaperFromDrawing => 'Celui du dessin';

  @override
  String get pdfPaperFit => 'Le dessin est mis à l’échelle du papier.';

  @override
  String get pdfColors => 'Couleurs';

  @override
  String get pdfColorsDrawn => 'Comme dans le dessin';

  @override
  String get pdfColorsGray => 'Niveaux de gris';

  @override
  String get pdfColorsBlack => 'Tout en noir';

  @override
  String get pdfFileType => 'Document PDF';

  @override
  String get preparingPdf => 'Préparation du PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Ces caractères n’ont pas pu être inclus et apparaissent sous la forme ? : $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Images omises : $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Impression impossible : $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Ajouter un ourlet';

  @override
  String get sheetStartMiter => 'Onglet au début';

  @override
  String get sheetEndMiter => 'Onglet à la fin';

  @override
  String get sheetReliefWidth => 'Largeur du grugeage';

  @override
  String get sheetReliefDepth => 'Profondeur du grugeage';

  @override
  String get sheetMeasure => 'Longueur depuis';

  @override
  String get sheetMeasureOutside => 'Faces extérieures';

  @override
  String get sheetMeasureTangent => 'Fin du pli';

  @override
  String get sheetMeasureInside => 'Faces intérieures';

  @override
  String get sheetBendOffset => 'Décalage';

  @override
  String get sheetEdgeOptions => 'Options de l\'arête';

  @override
  String get sheetRadiusType => 'Type de rayon';

  @override
  String get sheetRadiusInside => 'Intérieur';

  @override
  String get sheetRadiusOutside => 'Extérieur';

  @override
  String get sheetAngleType => 'Type d\'angle';

  @override
  String get sheetAngleBend => 'Angle de pliage';

  @override
  String get sheetAngleIncluded => 'Angle entre les faces';

  @override
  String get sheetBendTangent => 'Tangent au pli';

  @override
  String get sheetStartExtension => 'Prolongement au début';

  @override
  String get sheetEndExtension => 'Prolongement à la fin';

  @override
  String get sheetAsPart => 'Comme la pièce';

  @override
  String get sheetAddEdge => 'Plier une autre arête';

  @override
  String sheetHole(int number) {
    return 'Trou $number';
  }

  @override
  String get sheetRoundHole => 'Trou rond';

  @override
  String get sheetRectangularHole => 'Trou rectangulaire';

  @override
  String get sheetWidth => 'Largeur';

  @override
  String get sheetStartCorner => 'Coin au début';

  @override
  String get sheetEndCorner => 'Coin à la fin';

  @override
  String get sheetCornerOpen => 'Ouvert';

  @override
  String get sheetCornerMeet => 'Bords jointifs';

  @override
  String get sheetCornerCovers => 'Recouvre l\'autre';

  @override
  String get sheetCornerCovered => 'Recouvert par l\'autre';

  @override
  String get sheetGap => 'Jeu';

  @override
  String get sheetCloseCorners => 'Fermer les coins';

  @override
  String get propWidth => 'Largeur';

  @override
  String get propViewLocked => 'Vue verrouillée';

  @override
  String get propViewOn => 'Activée';

  @override
  String get propFrozenLayers => 'Calques gelés';

  @override
  String statusHidden(int count) {
    return '$count masqué(s)';
  }

  @override
  String get solids => 'Solides';

  @override
  String get solidAdd => 'Ajouter';

  @override
  String get solidBox => 'Boîte';

  @override
  String get solidWedge => 'Biseau';

  @override
  String get solidCylinder => 'Cylindre';

  @override
  String get solidCone => 'Cône';

  @override
  String get solidSphere => 'Sphère';

  @override
  String get solidTorus => 'Tore';

  @override
  String get solidExtrusion => 'Extrusion';

  @override
  String get solidRevolution => 'Révolution';

  @override
  String get solidExtrude => 'Extruder le contour';

  @override
  String get solidRevolve => 'Faire tourner le contour';

  @override
  String get solidOutlineHint =>
      'Pour une extrusion ou une révolution, sélectionnez d\'abord des contours fermés dans le dessin. Une ligne seule sélectionnée avec eux sert d\'axe.';

  @override
  String get solidTopRadius => 'Rayon supérieur';

  @override
  String get solidTubeRadius => 'Rayon du tube';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Supprimer le solide';

  @override
  String get solidOpen => 'Ouvrir des solides…';

  @override
  String get solidExportStep => 'Exporter en STEP…';

  @override
  String get solidExportStl => 'Exporter en STL…';

  @override
  String get solidNeedsOutline => 'Sélectionnez d\'abord un contour fermé.';

  @override
  String get statusTrack => 'REPEROBJ';

  @override
  String get statusTrackTooltip => 'Repérage d\'accrochage aux objets (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Clic droit pour les paramètres';
  }

  @override
  String get viewportLeave => 'Revenir à la feuille';

  @override
  String get textStyles => 'Styles de texte';

  @override
  String get textStyle => 'Style de texte';

  @override
  String get textStyleEdit => 'Modifier les styles de texte';

  @override
  String get propFont => 'Police';

  @override
  String get fontDefault => 'Police par défaut';

  @override
  String get fontsOfComputer => 'Utiliser les polices de cet ordinateur…';

  @override
  String get fontBold => 'Gras';

  @override
  String get fontItalic => 'Italique';

  @override
  String get textFixedHeight => 'Hauteur fixe (0 : demander)';

  @override
  String get textWidthFactor => 'Facteur de largeur';

  @override
  String get textSlant => 'Inclinaison (°)';

  @override
  String get dimStyles => 'Styles de cote';

  @override
  String get dimStyle => 'Style de cote';

  @override
  String get dimStyleAuto => 'Automatique';

  @override
  String get dimStyleNew => 'Nouveau style';

  @override
  String get dimStyleTaken => 'Un style porte déjà ce nom.';

  @override
  String get dimStyleEdit => 'Modifier les styles de cote';

  @override
  String get dimTextHeight => 'Hauteur du texte';

  @override
  String get dimArrowSize => 'Taille des flèches';

  @override
  String get dimDecimals => 'Décimales';

  @override
  String get dimTrailingZeros => 'Afficher les zéros de fin';

  @override
  String get dimScale => 'Échelle générale';

  @override
  String get dimFactor => 'Facteur de mesure';

  @override
  String get dimPrefix => 'Préfixe';

  @override
  String get dimSuffix => 'Suffixe';

  @override
  String get dimArrowheads => 'Extrémités';

  @override
  String get dimArrow => 'Flèche';

  @override
  String get dimTick => 'Trait oblique';

  @override
  String get dimTextPlace => 'Position du texte';

  @override
  String get dimTextAbove => 'Au-dessus de la ligne';

  @override
  String get dimTextInLine => 'Dans la ligne';

  @override
  String get dimTextBelow => 'Sous la ligne';

  @override
  String get dimTextTurn => 'Orientation du texte';

  @override
  String get dimTextAlong => 'Le long de la ligne';

  @override
  String get dimTextLevel => 'Horizontal';

  @override
  String get dimLineGap => 'Écart avec l’objet';

  @override
  String get dimLinePast => 'Dépassement de la ligne';

  @override
  String get sheetAddJog => 'Ajouter un décalage';

  @override
  String sheetJog(int number) {
    return 'Décalage $number';
  }

  @override
  String get sheetJogKeeps => 'La pièce garde sa taille';

  @override
  String get sheetJogAdds => 'Agrandit la pièce';

  @override
  String get sheetRoundStamp => 'Embouti rond';

  @override
  String get sheetRectangularStamp => 'Embouti rectangulaire';

  @override
  String get sheetAddLouvre => 'Persienne';

  @override
  String sheetStamp(int number) {
    return 'Embouti $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Persienne $number';
  }

  @override
  String get sheetDepth => 'Profondeur';

  @override
  String get sheetCornerRadius => 'Rayon des coins';

  @override
  String get sheetOpenBottom => 'Fond ouvert';

  @override
  String get sheetMakeStamp => 'Transformer en embouti';

  @override
  String get sheetDeleteForm => 'Supprimer';

  @override
  String get sheetProblemFormNoRoom =>
      'Un embouti, une persienne ou une nervure est trop près d\'un bord, d\'un pli, d\'un trou ou d\'un autre élément.';

  @override
  String get paperPortrait => 'Portrait';

  @override
  String get paperLandscape => 'Paysage';

  @override
  String get solidUnion => 'Union';

  @override
  String get solidSubtraction => 'Soustraction';

  @override
  String get solidIntersection => 'Intersection';

  @override
  String get solidPickOther => 'Cliquez sur le solide à combiner.';

  @override
  String get solidPickTool => 'Cliquez sur le solide à retirer.';

  @override
  String get solidSeparate => 'Séparer';

  @override
  String get solidPickEdges => 'Cliquez d\'abord sur des arêtes dans la vue.';

  @override
  String get solidRestoreEdges => 'Rétablir les arêtes';

  @override
  String get view3d => 'Vue 3D';

  @override
  String get backToPlan => 'Retour au plan';

  @override
  String get viewFrom => 'Vue depuis';

  @override
  String get viewSouthwest => 'Isométrique sud-ouest';

  @override
  String get viewSoutheast => 'Isométrique sud-est';

  @override
  String get viewNortheast => 'Isométrique nord-est';

  @override
  String get viewNorthwest => 'Isométrique nord-ouest';

  @override
  String get viewBottom => 'Dessous';

  @override
  String get viewBack => 'Arrière';

  @override
  String get viewLeft => 'Gauche';

  @override
  String get styleWireframe => 'Filaire';

  @override
  String get styleHidden => 'Lignes cachées';

  @override
  String get styleShaded => 'Ombré';

  @override
  String get styleShadedWithEdges => 'Ombré avec arêtes';

  @override
  String get importPdf => 'Importer un PDF…';

  @override
  String get importPdfAsDrawing => 'Importer comme dessin…';

  @override
  String get importPdfTitle => 'Importer un PDF';

  @override
  String get importButton => 'Importer';

  @override
  String get importPdfPages => 'Pages';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Cette page ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Les $countString pages';
  }

  @override
  String get importPdfScale => 'Échelle';

  @override
  String get importPdfScaleHelp =>
      'L\'échelle indiquée sur la feuille, pour que les longueurs soient à leur taille réelle.';

  @override
  String get importPdfScaleFound => 'Trouvée dans le PDF.';

  @override
  String get importPdfInto => 'Importer dans';

  @override
  String get importPdfInclude => 'Inclure';

  @override
  String get importPdfText => 'Texte';

  @override
  String get importPdfFills => 'Zones remplies';

  @override
  String get importPdfPictures => 'Images';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objets importés de $name',
      many: '$countString d’objets importés de $name',
      one: '$countString objet importé de $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'C\'est une numérisation ou une image : ses lignes ne peuvent pas être modifiées une à une.';

  @override
  String importPdfLeftOut(String items) {
    return 'Omis : $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Rien à importer dans $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name est protégé par un mot de passe et ne peut pas être ouvert';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Ces images du PDF ne sont pas dans le fichier : $files';
  }

  @override
  String get sketch => 'Esquisse';

  @override
  String get sketchEdit => 'Modifier l\'esquisse';

  @override
  String get sketchFinish => 'Terminer';

  @override
  String get sketchConflict =>
      'C\'est incompatible avec les autres contraintes et cotes.';

  @override
  String get sketchNeedless =>
      'L\'esquisse l\'impose déjà, ce n\'est pas nécessaire.';

  @override
  String get sketchHintSelect =>
      'Cliquez sur des lignes et des points pour les contraindre, ou faites-les glisser. Maj ajoute à la sélection.';

  @override
  String get sketchHintLine =>
      'Cliquez au début et à la fin de chaque ligne. Échap arrête.';

  @override
  String get sketchHintRectangle => 'Cliquez sur deux coins opposés.';

  @override
  String get sketchHintCircle =>
      'Cliquez sur le centre, puis sur un point du cercle.';

  @override
  String get sketchHintArc =>
      'Cliquez sur les deux extrémités de l\'arc, puis sur un point de celui-ci.';

  @override
  String get sketchHintFillet =>
      'Cliquez sur un coin entre deux lignes pour l\'arrondir.';

  @override
  String get sketchHintDimension =>
      'Cliquez sur une ligne, un cercle ou deux objets, puis à l\'emplacement de la cote.';

  @override
  String get sketchCoincident => 'Coïncident';

  @override
  String get sketchParallel => 'Parallèle';

  @override
  String get sketchCollinear => 'Colinéaire';

  @override
  String get sketchEqual => 'Égal';

  @override
  String get sketchSymmetric => 'Symétrique';

  @override
  String get sketchConcentric => 'Concentrique';

  @override
  String get sketchFixed => 'Fixe';

  @override
  String get sketchConstruction => 'Construction';

  @override
  String get sketchConstraints => 'Contraintes';

  @override
  String get sketchPickFirst =>
      'Sélectionnez des lignes, des cercles ou des points pour les contraindre.';

  @override
  String get sketchDimensions => 'Cotes';

  @override
  String get sketchDefined => 'Entièrement définie';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore $count dimensions ou positions libres',
      one: 'Encore 1 dimension ou position libre',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Ajuster au papier';

  @override
  String get pdfScaleHelp =>
      'Pour le modèle. Les présentations gardent leur propre échelle.';

  @override
  String get pdfCutOff =>
      'À cette échelle, le dessin est plus grand que le papier : ses bords sont coupés.';

  @override
  String get pdfArea => 'Partie du modèle';

  @override
  String get pdfAreaAll => 'Tout';

  @override
  String get pdfAreaView => 'Ce que montre la fenêtre';

  @override
  String get workshopDrawing => 'Dessin d\'atelier';

  @override
  String get workshopDrawingMenu => 'Créer un dessin d\'atelier…';

  @override
  String get workshopTitle => 'Titre';

  @override
  String get workshopNumber => 'Numéro de dessin';

  @override
  String get workshopRevision => 'Révision';

  @override
  String get workshopMaterial => 'Matière';

  @override
  String get workshopFinish => 'Finition';

  @override
  String get workshopDrawnBy => 'Dessiné par';

  @override
  String get workshopDate => 'Date';

  @override
  String get workshopHidden => 'Lignes cachées';

  @override
  String get workshopTangent => 'Lignes de début de pli';

  @override
  String get workshopSection => 'Vue en coupe';

  @override
  String workshopSectionName(String letters) {
    return 'Coupe $letters';
  }

  @override
  String get workshopIsometric => 'Isométrique';

  @override
  String get workshopBend => 'Pli';

  @override
  String get workshopSheet => 'Feuille';

  @override
  String get sketchHintTrim =>
      'Cliquez sur la partie d\'une ligne, d\'un arc ou d\'un cercle à supprimer.';

  @override
  String get viewPerspective => 'Perspective';

  @override
  String get sketchHintNew =>
      'Dessinez un contour fermé pour une plaque, ou la vue de côté ouverte d\'une pièce à plier.';

  @override
  String get sheetProfile => 'Profil';

  @override
  String get sheetEditProfile => 'Modifier le profil';

  @override
  String get sheetProfileFlip => 'Tôle de l\'autre côté de la ligne';

  @override
  String get sheetProfileDrives => 'Le profil fixe sa longueur et son pli.';

  @override
  String get assembly => 'Assemblage';

  @override
  String assemblyPart(int number) {
    return 'Pièce $number';
  }

  @override
  String get assemblyNoParts => 'Ce dessin ne contient aucune pièce 3D.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pièces',
      many: '$count pièces',
      one: '$count pièce',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Sélectionner';

  @override
  String get assemblyDrag => 'Glisser';

  @override
  String get assemblyFit => 'Ajuster';

  @override
  String get assemblySelectHint =>
      'Cliquez sur des pièces pour les sélectionner. Maintenez Maj pour en ajouter.';

  @override
  String get assemblyDragHint =>
      'Faites glisser une pièce le long de la face par laquelle vous la prenez.';

  @override
  String get assemblyFitFirst =>
      'Cliquez sur une face, un trou ou une arête de la pièce à déplacer.';

  @override
  String assemblyFitSecond(String part) {
    return 'Cliquez à l’endroit voulu sur une autre pièce. $part sera déplacée.';
  }

  @override
  String get assemblyRefused =>
      'C’est impossible avec les ajustements précédents.';

  @override
  String get assemblyDistance => 'Distance entre les deux';

  @override
  String get assemblyFlip => 'Retourner';

  @override
  String get assemblyNoneSelected => 'Aucune pièce sélectionnée';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pièces sélectionnées',
      many: '$count pièces sélectionnées',
      one: '$count pièce sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Déplacer';

  @override
  String get assemblyAngle => 'Angle';

  @override
  String assemblyTurn(String axis) {
    return 'Tourner autour de $axis';
  }

  @override
  String get assemblyTurned => 'Tourner';

  @override
  String get assemblyCopies => 'Copies en ligne';

  @override
  String get assemblyCount => 'Nombre de copies';

  @override
  String get assemblySpacing => 'Espacement';

  @override
  String get assemblyCopy => 'Copier';

  @override
  String get assemblyCheck => 'Vérifier';

  @override
  String get assemblyClashes => 'Rechercher les collisions';

  @override
  String get assemblyNoClash => 'Aucune pièce ne se chevauche.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paires de pièces se chevauchent',
      many: '$count paires de pièces se chevauchent',
      one: '$count paire de pièces se chevauche',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La surface de $count pièces présente des trous : la vérification n’est pas sûre pour elles.',
      many:
          'La surface de $count pièces présente des trous : la vérification n’est pas sûre pour elles.',
      one:
          'La surface de $count pièce présente des trous : la vérification n’est pas sûre pour elle.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Au moins $depth de profondeur';
  }

  @override
  String get assemblyPartsList => 'Nomenclature';

  @override
  String get assemblyItem => 'Repère';

  @override
  String get assemblyName => 'Nom';

  @override
  String get assemblyQuantity => 'Quantité';

  @override
  String get assemblySize => 'Dimensions hors tout';

  @override
  String get assemblyCopyList => 'Copier comme texte';

  @override
  String get lasercutMenu => 'Créer un fichier de découpe laser…';

  @override
  String get lasercutFile => 'Fichier de découpe laser';

  @override
  String get lasercutQuantity => 'Quantité';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solides sont ignorés : ils ne sont pas pliés dans une seule tôle.',
      one:
          '$countString solide est ignoré : il n\'est pas plié dans une seule tôle.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Il n\'y a ici aucune pièce de tôlerie à découper. Sélectionnez-en une ou ouvrez le dessin qui contient la pièce 3D.';

  @override
  String get visualStyle => 'Style visuel';

  @override
  String get styleRealistic => 'Réaliste';

  @override
  String get styleConceptual => 'Conceptuel';

  @override
  String get styleShadesOfGray => 'Niveaux de gris';

  @override
  String get styleXRay => 'Rayons X';

  @override
  String get styleSketchy => 'Esquisse';

  @override
  String get styleNeedsViewport => 'Sélectionnez d\'abord une fenêtre.';

  @override
  String get editPart => 'Modifier la pièce';

  @override
  String get turnOffLayer => 'Désactiver';

  @override
  String get sheetNewPart => 'Nouvelle pièce';

  @override
  String get sheetHistory => 'Historique';

  @override
  String get sheetExport => 'Exporter';

  @override
  String get sheetClickEdge => 'Cliquez sur une arête de la pièce.';

  @override
  String get sheetRename => 'Renommer';

  @override
  String get sheetRollBack => 'Revenir jusqu\'ici';

  @override
  String get sheetShowWhole => 'Afficher la pièce entière';

  @override
  String get sheetLeaveOut => 'Supprimer temporairement';

  @override
  String get sheetPutBack => 'Rétablir';

  @override
  String get sheetFeatureMenu => 'Options';

  @override
  String get sheetOtherStep => 'Non modifiable ici';

  @override
  String get snapNextPoint => 'Accrochage pour le point suivant';

  @override
  String get copyHistory => 'Copier l’historique';

  @override
  String get solidFaceAdd => 'Ajouter sur la face';

  @override
  String get solidFaceCut => 'Découper dans la face';

  @override
  String get solidPickFace =>
      'Cliquez sur une face plane pour y dessiner une esquisse.';

  @override
  String get solidFaceGone =>
      'La face sur laquelle ceci était esquissé n\'existe plus ; l\'élément reste donc où il était.';

  @override
  String get solidSketchHint => 'Dessinez un ou plusieurs contours fermés.';

  @override
  String get closeTab => 'Fermer l\'onglet';

  @override
  String get closeOtherTabs => 'Fermer les autres';

  @override
  String get closeTabsToRight => 'Fermer les onglets à droite';

  @override
  String get closeAllTabs => 'Tout fermer';

  @override
  String get sortTabsByName => 'Trier les onglets par nom';

  @override
  String get viewAllTabs => 'Afficher tous les onglets';

  @override
  String get openTabs => 'Onglets ouverts';

  @override
  String get tabs => 'Onglets';

  @override
  String get selectTabs => 'Sélectionner des onglets';

  @override
  String get searchTabs => 'Rechercher des onglets';

  @override
  String get clearTabSearch => 'Effacer la recherche';

  @override
  String get noMatchingTabs => 'Aucun onglet correspondant';

  @override
  String get closeSelectedTabs => 'Fermer la sélection';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString ouvert(s)';
  }

  @override
  String get saveCopies => 'Enregistrer des copies';

  @override
  String get saveChangesTitle => 'Enregistrer les modifications ?';

  @override
  String get dontSave => 'Ne pas enregistrer';

  @override
  String get saveAll => 'Tout enregistrer';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString documents comportent des modifications non enregistrées.',
      one: 'Un document comporte des modifications non enregistrées.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Afficher dans le dossier';

  @override
  String get couldNotShowInFolder =>
      'Impossible d’afficher le fichier dans son dossier.';

  @override
  String get sheetAddBend => 'Ajouter un pli';

  @override
  String sheetBend(int number) {
    return 'Pli $number';
  }

  @override
  String get sheetFromEdge => 'Distance à l\'arête';

  @override
  String get partFinishTip => 'Placer la pièce dans le dessin et revenir';

  @override
  String get partSaveFile => 'Enregistrer dans un fichier de pièce…';

  @override
  String get dockLeft => 'Ancrer à gauche';

  @override
  String get dockRight => 'Ancrer à droite';

  @override
  String get dockTop => 'Ancrer en haut';

  @override
  String get dockBottom => 'Ancrer en bas';

  @override
  String get dockFloat => 'Rendre flottant';

  @override
  String get dockCollapse => 'Réduire';

  @override
  String get dockExpand => 'Développer';

  @override
  String get dockReset => 'Réinitialiser la disposition des panneaux';

  @override
  String get panels => 'Panneaux';

  @override
  String get commandLinePanel => 'Ligne de commande';

  @override
  String get solidThroughAll => 'À travers tout';

  @override
  String get assemblyFits => 'Ajustements';

  @override
  String get assemblyRemoveFit => 'Supprimer l’ajustement';

  @override
  String get assemblyFixed => 'Fixe';

  @override
  String get photoTitle => 'Tracer une photo';

  @override
  String get photoSheet => 'Feuille de repères';

  @override
  String get photoFile => 'Photo';

  @override
  String get photoStepPrint =>
      'Imprimez la feuille de repères en taille réelle.';

  @override
  String get photoStepLay =>
      'Posez la pièce à plat entre les carrés, sous une lumière douce venant de partout. Les ombres dures déplacent les bords.';

  @override
  String get photoStepTake =>
      'Prenez la photo d\'en haut, avec tous les carrés dans l\'image.';

  @override
  String get photoRulerAcross => 'Règle, largeur';

  @override
  String get photoRulerDown => 'Règle, hauteur';

  @override
  String get photoRulerHelp =>
      'Les imprimantes respectent rarement la taille. Mesurez les deux lignes imprimées et entrez les valeurs lues.';

  @override
  String get photoEdge => 'Noirceur des bords';

  @override
  String get photoRound => 'Arrondir les cotes à';

  @override
  String get photoLeaveOut => 'Cliquez sur un trou pour l\'exclure.';

  @override
  String get photoMakePart => 'Créer une pièce de tôle';

  @override
  String get photoPlace => 'Ajouter au dessin';

  @override
  String get photoUnreadable =>
      'Cette image ne peut pas être ouverte ici. Essayez un JPEG ou un PNG.';

  @override
  String get photoNoSheet =>
      'La feuille de repères est introuvable. Au moins quatre carrés doivent être nets et entièrement visibles.';

  @override
  String get photoNotFlat =>
      'Les carrés ne s\'alignent pas. Posez la feuille à plat et reprenez la photo.';

  @override
  String get photoNoPart =>
      'Aucune pièce trouvée sur la feuille. Modifiez la noirceur des bords.';

  @override
  String get photoCutOff =>
      'La pièce dépasse sur les carrés. Prenez une feuille plus grande ou placez la pièce au milieu.';

  @override
  String sheetCut(int number) {
    return 'Découpe $number';
  }

  @override
  String get scanOpen => 'Ouvrir';

  @override
  String get scanUnits => 'Unités du fichier';

  @override
  String get scanUp => 'Haut';

  @override
  String scanSize(String size) {
    return 'Taille : $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points',
      one: '$countString point',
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
      other: '$countString triangles',
      one: '$countString triangle',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Il y a trop de points : 1 sur $countString est affiché.';
  }

  @override
  String get scanCompressed =>
      'Les scans LAZ compressés ne peuvent pas être ouverts. Exportez-le en LAS.';

  @override
  String get scanEmpty => 'Il ne contient aucun point.';

  @override
  String get scanUnreadable =>
      'Il est endommagé ou d’un type de scan que DartCAD ne connaît pas.';

  @override
  String scanKeepBeside(String files) {
    return 'Gardez ce scan dans le même dossier que le dessin : $files';
  }

  @override
  String get ribbonHome => 'Accueil';

  @override
  String get ribbonInsert => 'Insertion';

  @override
  String get ribbonAnnotate => 'Annoter';

  @override
  String get ribbonView => 'Vue';

  @override
  String get ribbonOutput => 'Sortie';

  @override
  String get ribbonLayout => 'Présentation';

  @override
  String get ribbonBlock => 'Éditeur de blocs';

  @override
  String get ribbonCollapse => 'Réduire le ruban';

  @override
  String get ribbonExpand => 'Développer le ruban';

  @override
  String get ribbonSelection => 'Sélection';

  @override
  String get ribbonUtilities => 'Utilitaires';

  @override
  String get ribbonClipboard => 'Presse-papiers';

  @override
  String get ribbonMarkup => 'Marques';

  @override
  String get ribbonCombine => 'Combiner';

  @override
  String get ribbonEdges => 'Arêtes';

  @override
  String get ribbonNavigate => 'Naviguer';

  @override
  String get ribbonViews2d => 'Vues 2D';

  @override
  String get ribbonViewports => 'Fenêtres';

  @override
  String get toolPolarArray => 'Réseau polaire';

  @override
  String get toolDimLinear => 'Linéaire';

  @override
  String get toolDimAligned => 'Alignée';

  @override
  String get toolDimOrdinate => 'Ordonnée';

  @override
  String get toolDimContinue => 'Continue';

  @override
  String get toolDimBaseline => 'Ligne de base';

  @override
  String get toolLayerIsolate => 'Isoler les calques';

  @override
  String get toolLayerRestore => 'Restaurer les calques';

  @override
  String get toolLayerOff => 'Désactiver les calques';

  @override
  String get toolCopyClip => 'Copier dans le presse-papiers';

  @override
  String get toolList => 'Liste';

  @override
  String get toolCoordinates => 'Coordonnées';

  @override
  String get toolCalculator => 'Calculatrice';

  @override
  String get toolFind => 'Rechercher';

  @override
  String get toolNewLayout => 'Nouvelle présentation';

  @override
  String get toolModelSpace => 'Objet dans la fenêtre';

  @override
  String get toolFilletEdge => 'Raccorder l’arête';

  @override
  String get toolChamferEdge => 'Chanfreiner l’arête';

  @override
  String get ribbonBends => 'Plis';

  @override
  String get ribbonCutouts => 'Trous et emboutis';

  @override
  String get ribbonCustomize => 'Personnaliser le ruban';

  @override
  String get ribbonCustomizeHint =>
      'Faites glisser les outils et les sections où vous voulez, ou double-cliquez sur un outil pour l’ajouter.';

  @override
  String get ribbonFindTool => 'Rechercher un outil';

  @override
  String get ribbonAdd => 'Ajouter au ruban';

  @override
  String get ribbonRemove => 'Retirer du ruban';

  @override
  String get ribbonLarge => 'Grand bouton';

  @override
  String get ribbonMoveUp => 'Monter';

  @override
  String get ribbonMoveDown => 'Descendre';

  @override
  String get ribbonNewTab => 'Nouvel onglet';

  @override
  String get ribbonNewGroup => 'Nouvelle section';

  @override
  String get ribbonShowTab => 'Afficher cet onglet';

  @override
  String get ribbonHideTab => 'Masquer cet onglet';

  @override
  String get ribbonReset => 'Rétablir le ruban standard';

  @override
  String get theme => 'Thème';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get sheetAddBead => 'Nervure';

  @override
  String sheetBead(int number) {
    return 'Nervure $number';
  }

  @override
  String get sheetSection => 'Section';

  @override
  String get sheetSectionRound => 'Ronde';

  @override
  String get sheetSectionFlat => 'Fond plat';

  @override
  String get sheetSectionV => 'En V';

  @override
  String get moveToNewWindow => 'Déplacer vers une nouvelle fenêtre';

  @override
  String get newWindow => 'Nouvelle fenêtre';

  @override
  String get newView => 'Nouvelle vue de ce dessin';

  @override
  String partEditing(String name) {
    return 'Modification de $name';
  }

  @override
  String get paperTitle => 'Tracer un dessin';

  @override
  String get paperStepTake =>
      'Ouvrez un scan, ou une photo prise d\'en haut avec les quatre coins du papier.';

  @override
  String get paperStepSize =>
      'Choisissez le format du papier, ou entrez la longueur réelle d\'une ligne.';

  @override
  String get paperOther => 'Autre';

  @override
  String get paperCorners => 'Déplacer les coins';

  @override
  String get paperUseCorners => 'Utiliser ces coins';

  @override
  String get paperCornersHelp =>
      'Faites glisser chaque poignée près d\'un coin du papier. Elle se cale ensuite sur le bord.';

  @override
  String get paperSmooth => 'Lisser les lignes tremblées';

  @override
  String get paperLetters => 'Garder les lettres';

  @override
  String get paperLength => 'Longueur';

  @override
  String get paperDiameter => 'Diamètre';

  @override
  String get paperRadius => 'Rayon';

  @override
  String get paperSizeHelp =>
      'Cliquez sur une ligne et entrez sa longueur réelle pour fixer l\'échelle.';

  @override
  String get paperNoLines =>
      'Aucune ligne trouvée. Modifiez la noirceur des bords.';

  @override
  String get sheetAddStiffener => 'Raidisseur';

  @override
  String sheetStiffener(int number) {
    return 'Raidisseur $number';
  }

  @override
  String get sheetAlongBend => 'Distance le long du pli';

  @override
  String get sheetStiffenerLength => 'Longueur de chaque côté';

  @override
  String get ribbonModify3d => 'Modifier en 3D';

  @override
  String get ribbonRotateAxis => 'Rotation autour d\'une droite';

  @override
  String get namedSizes => 'Cotes nommées';

  @override
  String get namedSizesHint =>
      'Une cote peut être un nombre, un nom ou une formule, comme width / 2 - 1.5. Modifiez-la ici et tout ce qui l’utilise suit.';

  @override
  String get namedSizesFormula => 'Cote ou formule';

  @override
  String get namedSizesValue => 'Valeur';

  @override
  String get sheetBendRule => 'Déplier selon';

  @override
  String get sheetOtherBends => 'Autres plis';

  @override
  String sheetEditBendTable(int count) {
    return 'Modifier la table de pliage ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Plis absents de la table : $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Plis mesurés pour chaque épaisseur, rayon intérieur et angle. Les rayons et angles intermédiaires sont calculés.';

  @override
  String get importCsv => 'Importer un CSV…';

  @override
  String get exportCsv => 'Exporter en CSV…';

  @override
  String get sheetBendTableColumns =>
      'La première ligne doit nommer les colonnes : Thickness, Radius, Angle et K-factor, Allowance ou Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'La ligne $line n\'est pas un pli.';
  }

  @override
  String get history3d => 'Pièces et historique';

  @override
  String get historyFilterHint => 'Filtrer les pièces et les étapes';

  @override
  String get historyNone => 'Ce dessin ne contient aucune pièce 3D.';

  @override
  String get historyNoMatch => 'Aucune pièce ni étape ne correspond.';

  @override
  String get historyEditPart => 'Modifier la pièce';

  @override
  String get historyHide => 'Masquer';

  @override
  String get historyShow => 'Afficher';

  @override
  String get scanAdd => 'Ajouter un scan 3D';

  @override
  String get scanFileType => 'Scans 3D';

  @override
  String get ribbonScans => 'Scans 3D';

  @override
  String get agents => 'Agents IA (MCP)';

  @override
  String get agentsAllow =>
      'Autoriser les agents de cet ordinateur à utiliser DartCAD';

  @override
  String get agentsAbout =>
      'Seuls les programmes de cet ordinateur qui possèdent la clé peuvent se connecter. DartCAD vous demande votre accord avant qu’un agent remplace un fichier.';

  @override
  String get agentsConnect =>
      'Pour connecter Claude Code, exécutez ceci une fois dans un terminal :';

  @override
  String get agentsCopy => 'Copier la commande';

  @override
  String get agentsNewKey => 'Nouvelle clé';

  @override
  String agentsFailed(String error) {
    return 'Les agents ne peuvent pas se connecter : $error';
  }

  @override
  String get agentsReplaceTitle => 'Autoriser l’agent à remplacer ce fichier ?';

  @override
  String agentsReplaceBody(String path) {
    return 'Un agent veut enregistrer par-dessus $path. Le contenu actuel du fichier serait perdu.';
  }

  @override
  String get viewportOtherView => 'Autre vue';

  @override
  String get viewportCurrentView => 'Vue 3D actuelle';

  @override
  String get viewportsFilter => 'Rechercher une fenêtre';

  @override
  String get viewportsNone => 'Cette présentation n\'a pas encore de fenêtre.';

  @override
  String get viewportsNoMatch => 'Aucune fenêtre ne correspond.';

  @override
  String get viewportsOnLayout =>
      'Ouvrez une présentation pour voir ses fenêtres.';

  @override
  String get viewportShowAll => 'Afficher tout le modèle';

  @override
  String get viewportWorkInside => 'Travailler dedans';

  @override
  String get solidSlant => 'Inclinaison';

  @override
  String get solidSlantDirection => 'Direction de l’inclinaison';

  @override
  String get solidSmooth => 'Côtés lisses';

  @override
  String get solidSquareStart => 'Perpendiculaire en bas';

  @override
  String get solidSquareEnd => 'Perpendiculaire en haut';

  @override
  String get stepAdd => 'Ajouter un fichier STEP/IGES/SAT';

  @override
  String get stepFileType => 'Fichiers STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Il existe déjà un bloc portant ce nom.';

  @override
  String get blocksFilter => 'Rechercher un bloc';

  @override
  String get blocksNoMatch => 'Aucun bloc ne correspond.';

  @override
  String get blockOptions => 'Options du bloc';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Placé $count fois dans le dessin',
      one: 'Placé $count fois dans le dessin',
      zero: 'Non utilisé dans le dessin',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Angle par pli dans les arcs (°)';

  @override
  String get sheetShellSeam => 'Orientation du joint (°)';

  @override
  String get sheetShellOutside => 'Les contours sont le côté extérieur';

  @override
  String get linksTitle => 'Références externes';

  @override
  String get linksReload => 'Tout recharger';

  @override
  String get linkOpen => 'Ouvrir le fichier';

  @override
  String get linkFind => 'Rechercher le fichier…';

  @override
  String get linkBind => 'Intégrer à ce dessin';

  @override
  String get linkChanged => 'Le fichier a changé';

  @override
  String get linkMissing => 'Fichier introuvable';

  @override
  String get linkOutside =>
      'Dans un dossier jamais ouvert : utilisez Rechercher le fichier';

  @override
  String get linkUnreadable => 'Fichier illisible';

  @override
  String linksChanged(String names) {
    return 'Fichiers modifiés : $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Rechargé : $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Fichiers référencés non chargés : $names';
  }

  @override
  String get linksShow => 'Afficher';

  @override
  String get linkSelf => 'Un dessin ne peut pas s’afficher lui-même.';

  @override
  String get chamferBy => 'Taille par';

  @override
  String get chamferEqual => 'Distances égales';

  @override
  String get chamferTwo => 'Deux distances';

  @override
  String get chamferAngle => 'Distance et angle';

  @override
  String get chamferSwap => 'Inverser les côtés';

  @override
  String get chamferSecond => 'Deuxième distance';

  @override
  String get toolThread => 'Filetage';

  @override
  String get threadSize => 'Taille du filetage';

  @override
  String get threadPitch => 'Pas';

  @override
  String get threadWhole => 'Toute la longueur';

  @override
  String get threadRemove => 'Supprimer le filetage';

  @override
  String get devTools => 'Outils de développement';

  @override
  String sheetBody(int number) {
    return 'Solide joint $number';
  }

  @override
  String get threadNone => 'Aucun';

  @override
  String get solidPulled => 'Face tirée';

  @override
  String get solidPushed => 'Face poussée';

  @override
  String get cutViewOff => 'Ne plus couper';

  @override
  String get shellRemove => 'Remplir à nouveau';

  @override
  String get propDensity => 'Densité (g/cm³)';

  @override
  String get propWeight => 'Poids (kg)';

  @override
  String get crashTitle => 'DartCAD a planté la dernière fois';

  @override
  String get crashQuestion =>
      'Envoyer ce rapport pour aider à corriger le problème ? Voici tout ce qui sera envoyé.';

  @override
  String get crashSend => 'Envoyer';

  @override
  String get crashDecline => 'Ne pas envoyer';

  @override
  String get crashSent => 'Rapport de plantage envoyé';

  @override
  String get crashFailure =>
      'Impossible d’envoyer le rapport. Vérifiez votre connexion et réessayez.';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get crashWebTitle =>
      'Une erreur s’est produite dans DartCAD lors de la dernière utilisation';

  @override
  String get saveAsDwg => 'Enregistrer en DWG…';

  @override
  String get dwgCheckFile =>
      'L’enregistrement au format DWG est nouveau. Vérifiez la copie dans le logiciel de CAO prévu avant de l’utiliser.';

  @override
  String get dwgInUse => 'Ce fichier est ouvert';

  @override
  String get dwgChooseAnother => 'Choisir un autre nom';

  @override
  String get dwgTransparency =>
      'Objets et calques qui perdent leur transparence';

  @override
  String get dwgClip => 'Limites de découpe';

  @override
  String get dwgLinks => 'Liens entre objets';

  @override
  String get dwgPartEdits =>
      'La copie ne contiendra pas toutes les modifications de la pièce.';

  @override
  String get dwgOtherData =>
      'Données enregistrées par d’autres logiciels que DartCAD n’affiche pas';

  @override
  String get dwgCopyTitle => 'Enregistrer une copie DWG ?';

  @override
  String get dwgNearestColor =>
      'Couleurs remplacées par la plus proche des 255 couleurs standard';

  @override
  String get dwgRenamed => 'Éléments renommés';

  @override
  String get dwgViewportLayers =>
      'Paramètres des calques de la fenêtre de présentation';

  @override
  String get dwgSolidEdges =>
      'Solides 3D dont seules les arêtes sont conservées';

  @override
  String get dwgSolidFaces => 'Faces des solides 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Impossible de vérifier ces chemins de référence dans la copie\n$names';
  }
}
