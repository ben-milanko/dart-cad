// coverage:ignore-file
// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations_ar.dart';
import 'dart_cad_viewer_localizations_de.dart';
import 'dart_cad_viewer_localizations_en.dart';
import 'dart_cad_viewer_localizations_es.dart';
import 'dart_cad_viewer_localizations_fr.dart';
import 'dart_cad_viewer_localizations_hi.dart';
import 'dart_cad_viewer_localizations_id.dart';
import 'dart_cad_viewer_localizations_it.dart';
import 'dart_cad_viewer_localizations_ja.dart';
import 'dart_cad_viewer_localizations_ko.dart';
import 'dart_cad_viewer_localizations_nl.dart';
import 'dart_cad_viewer_localizations_pl.dart';
import 'dart_cad_viewer_localizations_pt.dart';
import 'dart_cad_viewer_localizations_ru.dart';
import 'dart_cad_viewer_localizations_th.dart';
import 'dart_cad_viewer_localizations_tr.dart';
import 'dart_cad_viewer_localizations_uk.dart';
import 'dart_cad_viewer_localizations_vi.dart';
import 'dart_cad_viewer_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of DartCadViewerLocalizations
/// returned by `DartCadViewerLocalizations.of(context)`.
///
/// Applications need to include `DartCadViewerLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/dart_cad_viewer_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: DartCadViewerLocalizations.localizationsDelegates,
///   supportedLocales: DartCadViewerLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the DartCadViewerLocalizations.supportedLocales
/// property.
abstract class DartCadViewerLocalizations {
  DartCadViewerLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static DartCadViewerLocalizations? of(BuildContext context) {
    return Localizations.of<DartCadViewerLocalizations>(
      context,
      DartCadViewerLocalizations,
    );
  }

  static const LocalizationsDelegate<DartCadViewerLocalizations> delegate =
      _DartCadViewerLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('en', 'AU'),
    Locale('en', 'GB'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('id'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('ru'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// Button: dismisses a dialog without changes.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Button: confirms creating a new layer.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// Tooltip: clears the layer filter field.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Heading of the layer list panel.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get layersTitle;

  /// Shown after the layer list heading: visible layers out of all listed layers.
  ///
  /// In en, this message translates to:
  /// **'{visible}/{total}'**
  String layersVisibleCount(int visible, int total);

  /// Tooltip and dialog title for adding a layer; also the Undo label for it.
  ///
  /// In en, this message translates to:
  /// **'New layer'**
  String get newLayer;

  /// Button: makes every layer visible.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get layersShowAll;

  /// Button: hides every layer.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get layersShowNone;

  /// Hint text of the layer name filter field.
  ///
  /// In en, this message translates to:
  /// **'Filter layers'**
  String get layersFilterHint;

  /// Shown when the drawing has no layers.
  ///
  /// In en, this message translates to:
  /// **'No layers'**
  String get noLayers;

  /// Shown when no layer name matches the filter.
  ///
  /// In en, this message translates to:
  /// **'No layers match'**
  String get noLayersMatch;

  /// Label of the new layer name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get layerNameLabel;

  /// Error: the new layer name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get layerNameEmpty;

  /// Error: the new layer name is already used.
  ///
  /// In en, this message translates to:
  /// **'A layer with that name exists'**
  String get layerNameTaken;

  /// Tooltip on the current-layer marker.
  ///
  /// In en, this message translates to:
  /// **'Current layer: new objects go here'**
  String get currentLayerTooltip;

  /// Tooltip on the locked-layer marker.
  ///
  /// In en, this message translates to:
  /// **'Locked: can\'t be selected'**
  String get lockedLayerTooltip;

  /// Tooltip and menu item: hides every other layer (solo).
  ///
  /// In en, this message translates to:
  /// **'Show only this layer'**
  String get showOnlyThisLayer;

  /// Layer menu item: new objects go on this layer.
  ///
  /// In en, this message translates to:
  /// **'Make current'**
  String get makeLayerCurrent;

  /// Layer menu item: lock the layer.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lockLayer;

  /// Layer menu item: unlock the layer.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockLayer;

  /// Layer menu submenu: choose the layer color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get layerColor;

  /// Tooltip of the layer row menu button.
  ///
  /// In en, this message translates to:
  /// **'Layer options'**
  String get layerOptions;

  /// Undo label: a layer color change.
  ///
  /// In en, this message translates to:
  /// **'Layer color'**
  String get undoLayerColor;

  /// Undo label: a layer was locked.
  ///
  /// In en, this message translates to:
  /// **'Lock layer'**
  String get undoLockLayer;

  /// Undo label: a layer was unlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock layer'**
  String get undoUnlockLayer;

  /// Layer menu item: freeze the layer (hide it and the blocks placed on it). Use the localized AutoCAD term.
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get freezeLayer;

  /// Layer menu item: undo freezing the layer. Use the localized AutoCAD term.
  ///
  /// In en, this message translates to:
  /// **'Thaw'**
  String get thawLayer;

  /// Layer menu item, and the confirm button of the rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameLayer;

  /// Layer menu item: remove a layer that has nothing on it.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLayer;

  /// Tooltip on the Delete layer menu item when it is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Layer 0, the current layer and layers in use can\'t be deleted'**
  String get deleteLayerBlocked;

  /// Tooltip on the frozen-layer marker.
  ///
  /// In en, this message translates to:
  /// **'Frozen: hidden, with the blocks placed on it'**
  String get frozenLayerTooltip;

  /// Undo label: a layer was frozen.
  ///
  /// In en, this message translates to:
  /// **'Freeze layer'**
  String get undoFreezeLayer;

  /// Undo label: a layer was thawed.
  ///
  /// In en, this message translates to:
  /// **'Thaw layer'**
  String get undoThawLayer;

  /// Dialog title for renaming a layer; also the Undo label for it.
  ///
  /// In en, this message translates to:
  /// **'Rename layer'**
  String get undoRenameLayer;

  /// Undo label: a layer was deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete layer'**
  String get undoDeleteLayer;

  /// Undo label: layers were shown or hidden.
  ///
  /// In en, this message translates to:
  /// **'Layer visibility'**
  String get undoLayerVisibility;

  /// AutoCAD color/linetype/lineweight value: follow the layer. Use the localized AutoCAD term.
  ///
  /// In en, this message translates to:
  /// **'ByLayer'**
  String get colorByLayer;

  /// AutoCAD color/linetype/lineweight value: follow the block. Use the localized AutoCAD term.
  ///
  /// In en, this message translates to:
  /// **'ByBlock'**
  String get colorByBlock;

  /// AutoCAD index color 1.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// AutoCAD index color 2.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorYellow;

  /// AutoCAD index color 3.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// AutoCAD index color 4.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get colorCyan;

  /// AutoCAD index color 5.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// AutoCAD index color 6.
  ///
  /// In en, this message translates to:
  /// **'Magenta'**
  String get colorMagenta;

  /// AutoCAD index color 7.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colorWhite;

  /// AutoCAD index color 8.
  ///
  /// In en, this message translates to:
  /// **'Gray'**
  String get colorGray;

  /// AutoCAD index color 9.
  ///
  /// In en, this message translates to:
  /// **'Light gray'**
  String get colorLightGray;

  /// The solid linetype (AutoCAD CONTINUOUS).
  ///
  /// In en, this message translates to:
  /// **'Continuous'**
  String get linetypeContinuous;

  /// Lineweight value: the default lineweight.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get lineweightDefault;

  /// Name of model space (AutoCAD Model tab).
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get modelSpace;

  /// Name of what the drawing area shows while the block {name} is being edited, where a layout's name goes otherwise.
  ///
  /// In en, this message translates to:
  /// **'Block: {name}'**
  String blockSpace(String name);

  /// Drawing format when it is not known.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get formatUnknown;

  /// Object snap marker label (AutoCAD Endpoint).
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get osnapEndpoint;

  /// Object snap marker label (AutoCAD Midpoint).
  ///
  /// In en, this message translates to:
  /// **'Midpoint'**
  String get osnapMidpoint;

  /// Object snap marker label (AutoCAD Center).
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get osnapCenter;

  /// Object snap marker label (AutoCAD Quadrant).
  ///
  /// In en, this message translates to:
  /// **'Quadrant'**
  String get osnapQuadrant;

  /// Object snap marker label (AutoCAD Node).
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get osnapNode;

  /// Object snap marker label (AutoCAD Insertion).
  ///
  /// In en, this message translates to:
  /// **'Insertion'**
  String get osnapInsertion;

  /// Object snap marker label (AutoCAD Intersection).
  ///
  /// In en, this message translates to:
  /// **'Intersection'**
  String get osnapIntersection;

  /// Object snap marker label (AutoCAD Perpendicular).
  ///
  /// In en, this message translates to:
  /// **'Perpendicular'**
  String get osnapPerpendicular;

  /// Object snap marker label (AutoCAD Nearest).
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get osnapNearest;

  /// Polar tracking label by the cursor; angle is a formatted number of degrees.
  ///
  /// In en, this message translates to:
  /// **'Polar {angle}°'**
  String polarReadout(String angle);

  /// Object type name (Properties palette).
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get entityLine;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Point'**
  String get entityPoint;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get entityCircle;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Arc'**
  String get entityArc;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get entityEllipse;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Polyline'**
  String get entityPolyline;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'3D Polyline'**
  String get entity3dPolyline;

  /// Object type name (a filled 2D solid).
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get entitySolid;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'3D Face'**
  String get entity3dFace;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Spline'**
  String get entitySpline;

  /// Object type name (single-line text).
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get entityText;

  /// Object type name (multiline text, AutoCAD MTEXT).
  ///
  /// In en, this message translates to:
  /// **'MText'**
  String get entityMText;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Dimension'**
  String get entityDimension;

  /// Object type name (a block insert).
  ///
  /// In en, this message translates to:
  /// **'Block Reference'**
  String get entityBlockReference;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Viewport'**
  String get entityViewport;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Hatch'**
  String get entityHatch;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Leader'**
  String get entityLeader;

  /// Object type name.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get entityImage;

  /// Object type name: a masked area that hides what is under it.
  ///
  /// In en, this message translates to:
  /// **'Wipeout'**
  String get entityWipeout;

  /// Object type name: several parallel lines drawn as one.
  ///
  /// In en, this message translates to:
  /// **'Multiline'**
  String get entityMultiline;

  /// Object type name: a line without end in both directions.
  ///
  /// In en, this message translates to:
  /// **'Construction Line'**
  String get entityConstructionLine;

  /// Object type name: a line without end in one direction.
  ///
  /// In en, this message translates to:
  /// **'Ray'**
  String get entityRay;

  /// Object type name: a geometric tolerance frame.
  ///
  /// In en, this message translates to:
  /// **'Tolerance'**
  String get entityTolerance;

  /// Object type name: the definition of a block attribute (AutoCAD ATTDEF).
  ///
  /// In en, this message translates to:
  /// **'Attribute Definition'**
  String get entityAttributeDefinition;

  /// Draw command display name (tool palette, Undo label).
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get commandLine;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Polyline'**
  String get commandPolyline;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get commandCircle;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Arc'**
  String get commandArc;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get commandRectangle;

  /// Draw command display name; also the placeholder text previewed at the cursor.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get commandText;

  /// Draw command display name (ATTDEF): defines a block attribute; also the Undo label.
  ///
  /// In en, this message translates to:
  /// **'Attribute'**
  String get commandAttribute;

  /// Draw command display name (BLOCK): makes a block of objects; also the Undo label.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get commandBlock;

  /// Draw command display name (INSERT): puts a block into the drawing; also the Undo label.
  ///
  /// In en, this message translates to:
  /// **'Insert block'**
  String get commandInsert;

  /// Command display name (BEDIT): opens a block to change it; tool palette and context menu.
  ///
  /// In en, this message translates to:
  /// **'Edit block'**
  String get commandEditBlock;

  /// Command display name (ATTSYNC): gives placed blocks the attributes their block defines now; button and Undo label.
  ///
  /// In en, this message translates to:
  /// **'Update attributes'**
  String get commandUpdateAttributes;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Point'**
  String get commandPoint;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Polygon'**
  String get commandPolygon;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Dimension'**
  String get commandDimension;

  /// Draw command display name.
  ///
  /// In en, this message translates to:
  /// **'Hatch'**
  String get commandHatch;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get commandMove;

  /// Name of the CUTCLIP command and its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get commandCut;

  /// Name of the COPYBASE command, in menus: copies the selection to the clipboard, held by a point chosen first.
  ///
  /// In en, this message translates to:
  /// **'Copy with base point'**
  String get commandCopyBase;

  /// Name of the PASTECLIP command and its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get commandPaste;

  /// Name of the PASTEORIG command, in menus: pastes at the coordinates copied from.
  ///
  /// In en, this message translates to:
  /// **'Paste to original coordinates'**
  String get commandPasteOriginal;

  /// Option of PASTECLIP: paste at the coordinates copied from.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get keywordOriginal;

  /// Note when PASTECLIP has nothing to paste.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been copied'**
  String get noteClipboardEmpty;

  /// Command help (COPYCLIP).
  ///
  /// In en, this message translates to:
  /// **'Copy objects to the clipboard'**
  String get helpCopyclip;

  /// Command help (CUTCLIP).
  ///
  /// In en, this message translates to:
  /// **'Move objects to the clipboard'**
  String get helpCutclip;

  /// Command help (COPYBASE).
  ///
  /// In en, this message translates to:
  /// **'Copy objects to the clipboard, held by a base point'**
  String get helpCopybase;

  /// Command help (PASTECLIP).
  ///
  /// In en, this message translates to:
  /// **'Paste what was copied, at the pointer'**
  String get helpPasteclip;

  /// Command help (PASTEORIG).
  ///
  /// In en, this message translates to:
  /// **'Paste what was copied, where it was'**
  String get helpPasteorig;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commandCopy;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get commandRotate;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get commandScale;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get commandMirror;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Offset'**
  String get commandOffset;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get commandStretch;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get commandTrim;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get commandExtend;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Fillet'**
  String get commandFillet;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Chamfer'**
  String get commandChamfer;

  /// Modify command display name (cuts a gap in an object).
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get commandBreak;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Array'**
  String get commandArray;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get commandJoin;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Explode'**
  String get commandExplode;

  /// Modify command display name (AutoCAD MATCHPROP).
  ///
  /// In en, this message translates to:
  /// **'Match properties'**
  String get commandMatchProperties;

  /// Modify command display name.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get commandErase;

  /// Command line completion help for LINE.
  ///
  /// In en, this message translates to:
  /// **'Draw line segments'**
  String get helpLine;

  /// Help for PLINE.
  ///
  /// In en, this message translates to:
  /// **'Draw a polyline'**
  String get helpPline;

  /// Help for CIRCLE.
  ///
  /// In en, this message translates to:
  /// **'Circle by center and radius'**
  String get helpCircle;

  /// Help for ARC.
  ///
  /// In en, this message translates to:
  /// **'Arc through three points'**
  String get helpArc;

  /// Help for RECTANG.
  ///
  /// In en, this message translates to:
  /// **'Rectangle by two corners'**
  String get helpRectang;

  /// Help for ELLIPSE.
  ///
  /// In en, this message translates to:
  /// **'Ellipse by its axes'**
  String get helpEllipse;

  /// Help for POLYGON.
  ///
  /// In en, this message translates to:
  /// **'Regular polygon by center or edge'**
  String get helpPolygon;

  /// Help for TEXT.
  ///
  /// In en, this message translates to:
  /// **'Single-line text'**
  String get helpText;

  /// Help for MTEXT.
  ///
  /// In en, this message translates to:
  /// **'Text on several lines, wrapped in a box'**
  String get helpMtext;

  /// Help for POINT.
  ///
  /// In en, this message translates to:
  /// **'Point'**
  String get helpPoint;

  /// Help for ATTDEF.
  ///
  /// In en, this message translates to:
  /// **'Text each reference of a block has its own value for'**
  String get helpAttdef;

  /// Help for BLOCK.
  ///
  /// In en, this message translates to:
  /// **'Make a block of objects, to insert again and again'**
  String get helpBlock;

  /// Help for INSERT.
  ///
  /// In en, this message translates to:
  /// **'Insert a block'**
  String get helpInsert;

  /// Help for BEDIT.
  ///
  /// In en, this message translates to:
  /// **'Change a block everywhere it is placed'**
  String get helpBedit;

  /// Help for BCLOSE.
  ///
  /// In en, this message translates to:
  /// **'Leave the block being edited'**
  String get helpBclose;

  /// Help for ATTSYNC.
  ///
  /// In en, this message translates to:
  /// **'Give placed blocks the attributes their block has now'**
  String get helpAttsync;

  /// Help for DIMLINEAR.
  ///
  /// In en, this message translates to:
  /// **'Horizontal or vertical dimension'**
  String get helpDimlinear;

  /// Help for DIMALIGNED.
  ///
  /// In en, this message translates to:
  /// **'Dimension aligned to two points'**
  String get helpDimaligned;

  /// Help for HATCH.
  ///
  /// In en, this message translates to:
  /// **'Fill an area or closed objects'**
  String get helpHatch;

  /// Help for STRETCH.
  ///
  /// In en, this message translates to:
  /// **'Stretch the points inside a crossing window'**
  String get helpStretch;

  /// Help for MATCHPROP.
  ///
  /// In en, this message translates to:
  /// **'Copy properties from one object to others'**
  String get helpMatchprop;

  /// Help for JOIN.
  ///
  /// In en, this message translates to:
  /// **'Join connected lines, arcs and polylines'**
  String get helpJoin;

  /// Help for MOVE.
  ///
  /// In en, this message translates to:
  /// **'Move objects'**
  String get helpMove;

  /// Help for COPY.
  ///
  /// In en, this message translates to:
  /// **'Copy objects'**
  String get helpCopy;

  /// Help for ROTATE.
  ///
  /// In en, this message translates to:
  /// **'Rotate objects'**
  String get helpRotate;

  /// Help for SCALE.
  ///
  /// In en, this message translates to:
  /// **'Scale objects'**
  String get helpScale;

  /// Help for MIRROR.
  ///
  /// In en, this message translates to:
  /// **'Mirror objects'**
  String get helpMirror;

  /// Help for OFFSET.
  ///
  /// In en, this message translates to:
  /// **'Offset lines, circles, arcs and polylines'**
  String get helpOffset;

  /// Help for TRIM.
  ///
  /// In en, this message translates to:
  /// **'Trim objects at their intersections'**
  String get helpTrim;

  /// Help for EXTEND.
  ///
  /// In en, this message translates to:
  /// **'Extend lines, arcs and polylines to the nearest boundary'**
  String get helpExtend;

  /// Help for FILLET.
  ///
  /// In en, this message translates to:
  /// **'Round or square the corner between lines, arcs, circles or polyline segments'**
  String get helpFillet;

  /// Help for CHAMFER.
  ///
  /// In en, this message translates to:
  /// **'Bevel the corner between two lines'**
  String get helpChamfer;

  /// Help for BREAK.
  ///
  /// In en, this message translates to:
  /// **'Remove part of an object, or split it'**
  String get helpBreak;

  /// Help for EXPLODE.
  ///
  /// In en, this message translates to:
  /// **'Break blocks and polylines into their parts'**
  String get helpExplode;

  /// Help for ARRAY.
  ///
  /// In en, this message translates to:
  /// **'Copy objects in rows and columns'**
  String get helpArray;

  /// Help for ARRAYPOLAR.
  ///
  /// In en, this message translates to:
  /// **'Copy objects around a center'**
  String get helpArraypolar;

  /// Help for ERASE.
  ///
  /// In en, this message translates to:
  /// **'Erase objects'**
  String get helpErase;

  /// Help for UNDO.
  ///
  /// In en, this message translates to:
  /// **'Undo the last change'**
  String get helpUndo;

  /// Help for REDO.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get helpRedo;

  /// Help for ZOOM.
  ///
  /// In en, this message translates to:
  /// **'Zoom extents or window'**
  String get helpZoom;

  /// Help for DIST.
  ///
  /// In en, this message translates to:
  /// **'Measure a distance'**
  String get helpDist;

  /// Command prompt (LINE).
  ///
  /// In en, this message translates to:
  /// **'Specify first point'**
  String get promptFirstPoint;

  /// Command prompt (LINE, PLINE).
  ///
  /// In en, this message translates to:
  /// **'Specify next point'**
  String get promptNextPoint;

  /// Command prompt (PLINE).
  ///
  /// In en, this message translates to:
  /// **'Specify start point'**
  String get promptStartPoint;

  /// Command prompt (CIRCLE).
  ///
  /// In en, this message translates to:
  /// **'Specify center point'**
  String get promptCenterPoint;

  /// Command prompt (CIRCLE).
  ///
  /// In en, this message translates to:
  /// **'Specify radius (type a value or pick a point)'**
  String get promptRadius;

  /// Command prompt (ARC).
  ///
  /// In en, this message translates to:
  /// **'Specify start point of arc'**
  String get promptArcStart;

  /// Command prompt (ARC).
  ///
  /// In en, this message translates to:
  /// **'Specify second point of arc'**
  String get promptArcSecond;

  /// Command prompt (ARC).
  ///
  /// In en, this message translates to:
  /// **'Specify end point of arc'**
  String get promptArcEnd;

  /// Command prompt (RECTANG).
  ///
  /// In en, this message translates to:
  /// **'Specify first corner'**
  String get promptFirstCorner;

  /// Command prompt (RECTANG). Keep "@" and the comma: it is typed coordinate syntax.
  ///
  /// In en, this message translates to:
  /// **'Specify other corner (or @width,height)'**
  String get promptOtherCorner;

  /// Command prompt (ELLIPSE): an end of the first axis.
  ///
  /// In en, this message translates to:
  /// **'Specify endpoint of axis'**
  String get promptEllipseAxisStart;

  /// Command prompt (ELLIPSE).
  ///
  /// In en, this message translates to:
  /// **'Specify other endpoint of axis'**
  String get promptEllipseAxisEnd;

  /// Command prompt (ELLIPSE).
  ///
  /// In en, this message translates to:
  /// **'Specify center of ellipse'**
  String get promptEllipseCenter;

  /// Command prompt (ELLIPSE): from the center to the end of the second axis.
  ///
  /// In en, this message translates to:
  /// **'Specify distance to other axis'**
  String get promptEllipseOther;

  /// Command prompt (POLYGON); count is the default.
  ///
  /// In en, this message translates to:
  /// **'Enter number of sides <{count}>'**
  String promptPolygonSides(String count);

  /// Command prompt (POLYGON).
  ///
  /// In en, this message translates to:
  /// **'Specify center of polygon'**
  String get promptPolygonCenter;

  /// Command prompt (POLYGON): whether the corners lie on the circle, or its sides touch it. Use the same words as keywordInscribed and keywordCircumscribed.
  ///
  /// In en, this message translates to:
  /// **'Inscribed in circle or circumscribed about it? <Inscribed>'**
  String get promptPolygonFit;

  /// Command prompt (POLYGON).
  ///
  /// In en, this message translates to:
  /// **'Specify first endpoint of edge'**
  String get promptPolygonEdgeStart;

  /// Command prompt (POLYGON).
  ///
  /// In en, this message translates to:
  /// **'Specify second endpoint of edge'**
  String get promptPolygonEdgeEnd;

  /// Command prompt (POINT).
  ///
  /// In en, this message translates to:
  /// **'Specify a point'**
  String get promptPoint;

  /// Command prompt (TEXT).
  ///
  /// In en, this message translates to:
  /// **'Specify start point of text'**
  String get promptTextStart;

  /// Command prompt (TEXT); the default in angle brackets is accepted with Enter.
  ///
  /// In en, this message translates to:
  /// **'Specify height <{height}>'**
  String promptTextHeight(String height);

  /// Command prompt (TEXT).
  ///
  /// In en, this message translates to:
  /// **'Specify rotation angle of text <0>'**
  String get promptTextRotation;

  /// Command prompt of TEXT and MTEXT after choosing Style; the name of the style in use is in angle brackets.
  ///
  /// In en, this message translates to:
  /// **'Enter text style name <{name}>'**
  String promptTextStyle(String name);

  /// Command line note when the text style that was typed doesn't exist.
  ///
  /// In en, this message translates to:
  /// **'There is no text style called {name}'**
  String noteNoTextStyle(String name);

  /// Command prompt (TEXT): type the text.
  ///
  /// In en, this message translates to:
  /// **'Enter text'**
  String get promptEnterText;

  /// Command prompt (ATTDEF): type the short name of the attribute.
  ///
  /// In en, this message translates to:
  /// **'Enter the attribute\'s tag (its name, without spaces)'**
  String get promptAttributeTag;

  /// Command prompt (ATTDEF): type the question shown when the block is inserted.
  ///
  /// In en, this message translates to:
  /// **'Enter the question to ask when the block is inserted, or press Enter for none'**
  String get promptAttributeQuestion;

  /// Command prompt (ATTDEF): type the value the attribute has unless another is given.
  ///
  /// In en, this message translates to:
  /// **'Enter the default value, or press Enter for none'**
  String get promptAttributeDefault;

  /// Command prompt (BLOCK): type the new block's name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the block'**
  String get promptBlockName;

  /// Command prompt (BLOCK) when a block of that name exists; No is the default. Followed by the options Yes and No.
  ///
  /// In en, this message translates to:
  /// **'Block \"{name}\" already exists. Replace it everywhere? <No>'**
  String promptRedefineBlock(String name);

  /// Command prompt (INSERT): type or tap the name of the block to insert. May be followed by the last one in angle brackets.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the block to insert'**
  String get promptInsertName;

  /// Command prompt (BEDIT): type or tap the name of the block to open. May be followed by the last one in angle brackets.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the block to edit'**
  String get promptEditBlock;

  /// Command prompt (ATTSYNC): type or tap the name of the block whose placed copies get its current attributes.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the block whose placed copies to update'**
  String get promptSyncBlock;

  /// Command prompt (INSERT): where the block goes. Followed by the options Scale and Rotate.
  ///
  /// In en, this message translates to:
  /// **'Specify insertion point'**
  String get promptInsertionPoint;

  /// Command prompt (MTEXT).
  ///
  /// In en, this message translates to:
  /// **'Specify opposite corner (or type a width)'**
  String get promptMtextCorner;

  /// Command prompt (MTEXT).
  ///
  /// In en, this message translates to:
  /// **'Enter next line (Enter to finish)'**
  String get promptMtextNext;

  /// Command prompt (modify commands).
  ///
  /// In en, this message translates to:
  /// **'Select objects'**
  String get promptSelectObjects;

  /// Command prompt (MOVE, COPY, ROTATE, SCALE, STRETCH).
  ///
  /// In en, this message translates to:
  /// **'Specify base point'**
  String get promptBasePoint;

  /// Command prompt (MOVE, STRETCH).
  ///
  /// In en, this message translates to:
  /// **'Specify second point'**
  String get promptSecondPoint;

  /// Command prompt (COPY): Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify second point (Enter to finish)'**
  String get promptSecondPointOrEnter;

  /// Command prompt (ROTATE).
  ///
  /// In en, this message translates to:
  /// **'Specify rotation angle'**
  String get promptRotationAngle;

  /// Command prompt (SCALE).
  ///
  /// In en, this message translates to:
  /// **'Specify scale factor'**
  String get promptScaleFactor;

  /// Command prompt (MIRROR).
  ///
  /// In en, this message translates to:
  /// **'Specify first point of mirror line'**
  String get promptMirrorFirst;

  /// Command prompt (MIRROR).
  ///
  /// In en, this message translates to:
  /// **'Specify second point of mirror line'**
  String get promptMirrorSecond;

  /// Command prompt (MIRROR); the default in angle brackets is the "No" keyword.
  ///
  /// In en, this message translates to:
  /// **'Erase source objects? <No>'**
  String get promptEraseSource;

  /// Command prompt (OFFSET).
  ///
  /// In en, this message translates to:
  /// **'Specify offset distance'**
  String get promptOffsetDistance;

  /// Command prompt (OFFSET) with the last distance as the default.
  ///
  /// In en, this message translates to:
  /// **'Specify offset distance <{distance}>'**
  String promptOffsetDistanceDefault(String distance);

  /// Command prompt (OFFSET).
  ///
  /// In en, this message translates to:
  /// **'Select object to offset (Enter to finish)'**
  String get promptOffsetSelect;

  /// Command prompt (OFFSET).
  ///
  /// In en, this message translates to:
  /// **'Specify point on side to offset'**
  String get promptOffsetSide;

  /// Command prompt (TRIM).
  ///
  /// In en, this message translates to:
  /// **'Select object to trim (Enter to finish)'**
  String get promptTrimSelect;

  /// Command prompt (EXTEND).
  ///
  /// In en, this message translates to:
  /// **'Select object to extend (Enter to finish)'**
  String get promptExtendSelect;

  /// Command prompt (FILLET).
  ///
  /// In en, this message translates to:
  /// **'Specify fillet radius <{radius}>'**
  String promptFilletRadius(String radius);

  /// Command prompt (FILLET).
  ///
  /// In en, this message translates to:
  /// **'Select first object (radius {radius})'**
  String promptFilletFirst(String radius);

  /// Command prompt (FILLET).
  ///
  /// In en, this message translates to:
  /// **'Select second object'**
  String get promptFilletSecond;

  /// Command prompt (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Select second line'**
  String get promptChamferSecond;

  /// Command prompt (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Specify first chamfer distance <{distance}>'**
  String promptChamferDistance1(String distance);

  /// Command prompt (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Specify second chamfer distance <{distance}>'**
  String promptChamferDistance2(String distance);

  /// Command prompt (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Select first line (distances {first}, {second})'**
  String promptChamferFirst(String first, String second);

  /// Command prompt (BREAK).
  ///
  /// In en, this message translates to:
  /// **'Select object to break'**
  String get promptBreakSelect;

  /// Command prompt (BREAK).
  ///
  /// In en, this message translates to:
  /// **'Specify first break point'**
  String get promptBreakFirst;

  /// Command prompt (BREAK); @ is typed.
  ///
  /// In en, this message translates to:
  /// **'Specify second break point (@ splits without a gap)'**
  String get promptBreakSecond;

  /// Command prompt (ARRAY).
  ///
  /// In en, this message translates to:
  /// **'Enter number of rows <1>'**
  String get promptArrayRows;

  /// Command prompt (ARRAY).
  ///
  /// In en, this message translates to:
  /// **'Enter number of columns <4>'**
  String get promptArrayColumns;

  /// Command prompt (ARRAY).
  ///
  /// In en, this message translates to:
  /// **'Specify the distance between rows'**
  String get promptArrayRowGap;

  /// Command prompt (ARRAY).
  ///
  /// In en, this message translates to:
  /// **'Specify the distance between columns'**
  String get promptArrayColumnGap;

  /// Command prompt (ARRAYPOLAR).
  ///
  /// In en, this message translates to:
  /// **'Specify center point of array'**
  String get promptPolarCenter;

  /// Command prompt (ARRAYPOLAR).
  ///
  /// In en, this message translates to:
  /// **'Enter number of items <6>'**
  String get promptPolarCount;

  /// Command prompt (ARRAYPOLAR).
  ///
  /// In en, this message translates to:
  /// **'Specify the angle to fill <360>'**
  String get promptPolarAngle;

  /// Command prompt (DIMLINEAR).
  ///
  /// In en, this message translates to:
  /// **'Specify first extension line origin'**
  String get promptDimFirst;

  /// Command prompt (DIMLINEAR).
  ///
  /// In en, this message translates to:
  /// **'Specify second extension line origin'**
  String get promptDimSecond;

  /// Command prompt (DIMLINEAR).
  ///
  /// In en, this message translates to:
  /// **'Specify dimension line location'**
  String get promptDimLocation;

  /// Command prompt (HATCH): the click fills the area around it; pattern is the current pattern name (Solid, Lines or Cross).
  ///
  /// In en, this message translates to:
  /// **'Click inside an area to hatch ({pattern})'**
  String promptHatchPick(String pattern);

  /// Command prompt (HATCH); pattern is the current pattern name (Solid, Lines or Cross).
  ///
  /// In en, this message translates to:
  /// **'Select closed boundaries, Enter to hatch ({pattern})'**
  String promptHatchSelect(String pattern);

  /// Command prompt (STRETCH).
  ///
  /// In en, this message translates to:
  /// **'Specify first corner of crossing window'**
  String get promptStretchFirst;

  /// Command prompt (STRETCH).
  ///
  /// In en, this message translates to:
  /// **'Specify opposite corner'**
  String get promptStretchOpposite;

  /// Command prompt (MATCHPROP).
  ///
  /// In en, this message translates to:
  /// **'Select source object'**
  String get promptMatchSource;

  /// Command prompt (MATCHPROP).
  ///
  /// In en, this message translates to:
  /// **'Select destination object(s) (Enter to finish)'**
  String get promptMatchDestination;

  /// Command option label (LINE, PLINE). The English first letter C still selects it.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get keywordClose;

  /// Command option label (LINE, PLINE). The English letter U still selects it.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get keywordUndo;

  /// Command option label (MIRROR).
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get keywordYes;

  /// Command option label (MIRROR).
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get keywordNo;

  /// Command option label (FILLET).
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get keywordRadius;

  /// Command option (ELLIPSE).
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get keywordCenter;

  /// Command option (POLYGON): draw from one side.
  ///
  /// In en, this message translates to:
  /// **'Edge'**
  String get keywordEdge;

  /// Command option (POLYGON): inside the circle.
  ///
  /// In en, this message translates to:
  /// **'Inscribed'**
  String get keywordInscribed;

  /// Command option (POLYGON): around the circle.
  ///
  /// In en, this message translates to:
  /// **'Circumscribed'**
  String get keywordCircumscribed;

  /// Command option (MTEXT): text height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get keywordHeight;

  /// Command option (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get keywordDistance;

  /// Command option (BREAK): choose the first break point again.
  ///
  /// In en, this message translates to:
  /// **'First point'**
  String get keywordFirst;

  /// Hatch pattern option (HATCH).
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get keywordSolid;

  /// Hatch pattern option (HATCH).
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get keywordLines;

  /// Hatch pattern option (HATCH): cross-hatching.
  ///
  /// In en, this message translates to:
  /// **'Cross'**
  String get keywordCross;

  /// Command line message (OFFSET): the distance is more than the shape has room for.
  ///
  /// In en, this message translates to:
  /// **'Nothing is left of the object at that distance.'**
  String get noteOffsetNothing;

  /// Command line message (EXTEND).
  ///
  /// In en, this message translates to:
  /// **'No boundary in that direction.'**
  String get noteNoBoundary;

  /// Command line message (TRIM).
  ///
  /// In en, this message translates to:
  /// **'Object does not cross a cutting edge.'**
  String get noteNoCuttingEdge;

  /// Command line message; FILLET is the command name and stays English.
  ///
  /// In en, this message translates to:
  /// **'FILLET works on lines, arcs, circles and 2D polylines.'**
  String get noteFilletUnsupported;

  /// Command line message (FILLET).
  ///
  /// In en, this message translates to:
  /// **'No fillet with that radius fits there.'**
  String get noteFilletFailed;

  /// Command line message (CHAMFER).
  ///
  /// In en, this message translates to:
  /// **'Lines are parallel or too short for those distances.'**
  String get noteChamferFailed;

  /// Command line message; BREAK is the command name and stays English.
  ///
  /// In en, this message translates to:
  /// **'BREAK works on lines, arcs, circles, ellipses and polylines.'**
  String get noteBreakUnsupported;

  /// Command line message (BREAK).
  ///
  /// In en, this message translates to:
  /// **'Nothing to break between those points.'**
  String get noteBreakFailed;

  /// Command line message (EXPLODE).
  ///
  /// In en, this message translates to:
  /// **'Nothing in the selection explodes.'**
  String get noteNothingExplodes;

  /// Command line message (EXPLODE).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 object could not be exploded.} other{{count} objects could not be exploded.}}'**
  String noteNotExploded(int count);

  /// Command line message (HATCH).
  ///
  /// In en, this message translates to:
  /// **'The selected objects don\'t enclose a closed area.'**
  String get noteHatchNeedsClosed;

  /// Command line message (HATCH): nothing closes in the place clicked.
  ///
  /// In en, this message translates to:
  /// **'No closed area around that point.'**
  String get noteHatchNoArea;

  /// Command line message (HATCH): the lines around the place clicked don't quite meet. size is a length, point the coordinates of the gap.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The boundary has a gap of {size} at {point}.} other{The boundary has {count} gaps, the widest {size} at {point}.}}'**
  String noteHatchGap(int count, String size, String point);

  /// Command line message (JOIN).
  ///
  /// In en, this message translates to:
  /// **'Nothing in the selection connects end to end.'**
  String get noteNothingJoins;

  /// Command line message (JOIN).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 object joined into a polyline.} other{{count} objects joined into a polyline.}}'**
  String noteJoined(int count);

  /// Command line message (BLOCK): the typed name can't be used.
  ///
  /// In en, this message translates to:
  /// **'That can\'t be a block\'s name.'**
  String get noteBlockName;

  /// Command line message (BLOCK, INSERT): the objects or the block to insert already show the block being defined.
  ///
  /// In en, this message translates to:
  /// **'Block \"{name}\" can\'t contain itself.'**
  String noteBlockInItself(String name);

  /// Command prompt (INSERT) when the drawing has nothing to insert.
  ///
  /// In en, this message translates to:
  /// **'This drawing has no blocks. Make one with BLOCK.'**
  String get noteNoBlocks;

  /// Command line message (INSERT): no block has the typed name.
  ///
  /// In en, this message translates to:
  /// **'There is no block \"{name}\".'**
  String noteNoSuchBlock(String name);

  /// Command line message (ATTSYNC): how many placed blocks were updated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to update.} =1{1 placed block updated.} other{{count} placed blocks updated.}}'**
  String noteAttributesUpdated(int count);

  /// Command line history line when a command starts; name is the English command name.
  ///
  /// In en, this message translates to:
  /// **'Command: {name}'**
  String historyCommand(String name);

  /// Command line history line when a command is canceled (AutoCAD *Cancel*).
  ///
  /// In en, this message translates to:
  /// **'*Cancel*'**
  String get historyCancel;

  /// Command line history after UNDO; label names the change.
  ///
  /// In en, this message translates to:
  /// **'Undid {label}'**
  String historyUndid(String label);

  /// Command line history for an unknown command name.
  ///
  /// In en, this message translates to:
  /// **'Unknown command \"{name}\".'**
  String historyUnknownCommand(String name);

  /// Command line history for input the command could not use.
  ///
  /// In en, this message translates to:
  /// **'Invalid input \"{input}\".'**
  String historyInvalidInput(String input);

  /// Undo label: a generic edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get undoEdit;

  /// Undo label: objects added.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get undoAdd;

  /// Undo label: properties changed.
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get undoProperties;

  /// Undo label: a grip was dragged.
  ///
  /// In en, this message translates to:
  /// **'Grip edit'**
  String get undoGripEdit;

  /// Command prompt (AREA) after choosing its Object option.
  ///
  /// In en, this message translates to:
  /// **'Select a closed object'**
  String get promptAreaObject;

  /// AREA option: measure an object instead of picking corner points.
  ///
  /// In en, this message translates to:
  /// **'Object'**
  String get keywordObject;

  /// Result of AREA, in the command history and by the cursor. Both values carry their units.
  ///
  /// In en, this message translates to:
  /// **'Area {area}, perimeter {perimeter}'**
  String noteArea(String area, String perimeter);

  /// Follows the result of AREA once several objects are measured: the sum of their areas.
  ///
  /// In en, this message translates to:
  /// **'Total area {area}'**
  String noteAreaTotal(String area);

  /// Command history note (AREA): the picked object is open, like a line.
  ///
  /// In en, this message translates to:
  /// **'That object isn\'t closed, so it has no area.'**
  String get noteAreaNotClosed;

  /// Command help: AREA.
  ///
  /// In en, this message translates to:
  /// **'Measure an area and its perimeter'**
  String get helpArea;

  /// Command help: FIND.
  ///
  /// In en, this message translates to:
  /// **'Find text in the drawing'**
  String get helpFind;

  /// Hint in the empty find field, and the name of its button and menu item.
  ///
  /// In en, this message translates to:
  /// **'Find text'**
  String get findHint;

  /// Find bar: nothing in the drawing contains the text. Space is tight.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get findNoMatches;

  /// Find bar button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous match (Shift+Enter)'**
  String get findPrevious;

  /// Find bar button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Next match (Enter)'**
  String get findNext;

  /// Find bar button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Close (Esc)'**
  String get findClose;

  /// PLINE option: give the included angle of an arc.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get keywordAngle;

  /// CIRCLE option: give the diameter instead of the radius.
  ///
  /// In en, this message translates to:
  /// **'Diameter'**
  String get keywordDiameter;

  /// PLINE option: give the direction an arc starts in.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get keywordDirection;

  /// PLINE option: give the width of a segment from its middle to its edge.
  ///
  /// In en, this message translates to:
  /// **'Halfwidth'**
  String get keywordHalfwidth;

  /// PLINE option: a segment of a given length straight ahead, or the chord length of an arc.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get keywordLength;

  /// ROTATE and SCALE option: pick two points that give the new angle or length.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get keywordPoints;

  /// ROTATE and SCALE option: give a present angle or length and what it is to become.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get keywordReference;

  /// PLINE option: give a point the arc passes through, then its end.
  ///
  /// In en, this message translates to:
  /// **'Second point'**
  String get keywordSecond;

  /// PLINE option: give the width of a segment.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get keywordWidth;

  /// Command prompt (CIRCLE through three points).
  ///
  /// In en, this message translates to:
  /// **'Specify first point on circle'**
  String get promptCircleFirst;

  /// Command prompt (CIRCLE through three points).
  ///
  /// In en, this message translates to:
  /// **'Specify second point on circle'**
  String get promptCircleSecond;

  /// Command prompt (CIRCLE through three points).
  ///
  /// In en, this message translates to:
  /// **'Specify third point on circle'**
  String get promptCircleThird;

  /// Command prompt (CIRCLE, after its Diameter option).
  ///
  /// In en, this message translates to:
  /// **'Specify diameter (type a value or pick a point)'**
  String get promptDiameter;

  /// Command prompt (CIRCLE by the two ends of a diameter).
  ///
  /// In en, this message translates to:
  /// **'Specify first endpoint of diameter'**
  String get promptDiameterFirst;

  /// Command prompt (CIRCLE by the two ends of a diameter).
  ///
  /// In en, this message translates to:
  /// **'Specify second endpoint of diameter'**
  String get promptDiameterSecond;

  /// Command prompt (PLINE Width). {width} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify starting width <{width}>'**
  String promptWidthStart(String width);

  /// Command prompt (PLINE Width). {width} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify ending width <{width}>'**
  String promptWidthEnd(String width);

  /// Command prompt (PLINE Halfwidth). {width} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify starting half-width <{width}>'**
  String promptHalfwidthStart(String width);

  /// Command prompt (PLINE Halfwidth). {width} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify ending half-width <{width}>'**
  String promptHalfwidthEnd(String width);

  /// Command prompt (PLINE Length).
  ///
  /// In en, this message translates to:
  /// **'Specify length of segment'**
  String get promptSegmentLength;

  /// Command prompt (PLINE arc): the angle the arc turns through.
  ///
  /// In en, this message translates to:
  /// **'Specify included angle'**
  String get promptArcAngle;

  /// Command prompt (PLINE arc).
  ///
  /// In en, this message translates to:
  /// **'Specify radius of arc'**
  String get promptArcRadius;

  /// Command prompt (PLINE arc): the tangent direction at its start.
  ///
  /// In en, this message translates to:
  /// **'Specify start direction of arc'**
  String get promptArcDirection;

  /// Command prompt (PLINE arc): straight distance between the ends of the arc.
  ///
  /// In en, this message translates to:
  /// **'Specify length of chord'**
  String get promptChordLength;

  /// Command prompt (PLINE arc): direction of the straight line between the ends of the arc.
  ///
  /// In en, this message translates to:
  /// **'Specify direction of chord'**
  String get promptChordDirection;

  /// Command prompt (ROTATE Reference). 0 is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify reference angle <0>'**
  String get promptReferenceAngle;

  /// Command prompt (SCALE Reference). 1 is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify reference length <1>'**
  String get promptReferenceLength;

  /// Command prompt (ROTATE Reference): what the reference angle becomes.
  ///
  /// In en, this message translates to:
  /// **'Specify new angle'**
  String get promptNewAngle;

  /// Command prompt (SCALE Reference): what the reference length becomes.
  ///
  /// In en, this message translates to:
  /// **'Specify new length'**
  String get promptNewLength;

  /// Command history when PLINE starts with a width set earlier.
  ///
  /// In en, this message translates to:
  /// **'Current line width is {width}'**
  String notePolylineWidth(String width);

  /// Option while selecting objects: select everything. Typed as ALL.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get keywordAll;

  /// Option while selecting objects: the object drawn last.
  ///
  /// In en, this message translates to:
  /// **'Last'**
  String get keywordLast;

  /// Option while selecting objects: what the last command worked on.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get keywordPrevious;

  /// Option of ZOOM: show the whole drawing.
  ///
  /// In en, this message translates to:
  /// **'Extents'**
  String get keywordExtents;

  /// Prompt of ZOOM. 2x is typed as it is, for twice as large.
  ///
  /// In en, this message translates to:
  /// **'Drag a box, or type a scale such as 2x'**
  String get promptZoom;

  /// Option while selecting objects: draw a line, and select what it crosses.
  ///
  /// In en, this message translates to:
  /// **'Fence'**
  String get keywordFence;

  /// Option while moving a grip: measure from another point.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get keywordBase;

  /// Option while moving a grip: finish.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get keywordExit;

  /// Prompt while moving a grip of an object: where it goes.
  ///
  /// In en, this message translates to:
  /// **'Specify stretch point'**
  String get promptStretchPoint;

  /// Prompt while picking objects to take out of the selection (REMOVE).
  ///
  /// In en, this message translates to:
  /// **'Select objects to remove from the selection'**
  String get promptRemoveObjects;

  /// Command name in Undo labels (LENGTHEN).
  ///
  /// In en, this message translates to:
  /// **'Lengthen'**
  String get commandLengthen;

  /// Command name in Undo labels (DIVIDE).
  ///
  /// In en, this message translates to:
  /// **'Divide'**
  String get commandDivide;

  /// Command name in Undo labels (MEASURE: points at equal distances along an object).
  ///
  /// In en, this message translates to:
  /// **'Measure'**
  String get commandMeasure;

  /// Command name in Undo labels (ALIGN).
  ///
  /// In en, this message translates to:
  /// **'Align'**
  String get commandAlign;

  /// Help for LENGTHEN.
  ///
  /// In en, this message translates to:
  /// **'Change the length of lines, arcs and polylines'**
  String get helpLengthen;

  /// Help for DIVIDE.
  ///
  /// In en, this message translates to:
  /// **'Put points between equal parts of an object'**
  String get helpDivide;

  /// Help for MEASURE.
  ///
  /// In en, this message translates to:
  /// **'Put points at equal distances along an object'**
  String get helpMeasure;

  /// Help for ALIGN.
  ///
  /// In en, this message translates to:
  /// **'Move and turn objects to line up with points'**
  String get helpAlign;

  /// LENGTHEN option: give how much longer or shorter.
  ///
  /// In en, this message translates to:
  /// **'Delta'**
  String get keywordDelta;

  /// LENGTHEN option: move an end with the cursor.
  ///
  /// In en, this message translates to:
  /// **'Dynamic'**
  String get keywordDynamic;

  /// LENGTHEN option: give the new length as a percentage of the present one.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get keywordPercent;

  /// LENGTHEN option: give the whole new length.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get keywordTotal;

  /// Command prompt (LENGTHEN) before an option is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose how to change the length, or select an object to see it'**
  String get promptLengthenFirst;

  /// Command prompt (LENGTHEN): click objects at the end to move.
  ///
  /// In en, this message translates to:
  /// **'Select object to change (Enter to finish)'**
  String get promptLengthenSelect;

  /// Command prompt (LENGTHEN Dynamic).
  ///
  /// In en, this message translates to:
  /// **'Specify new endpoint'**
  String get promptLengthenEnd;

  /// Command prompt (LENGTHEN Delta); negative makes it shorter.
  ///
  /// In en, this message translates to:
  /// **'Enter change in length'**
  String get promptLengthenDelta;

  /// Command prompt (LENGTHEN Delta Angle), for arcs.
  ///
  /// In en, this message translates to:
  /// **'Enter change in angle'**
  String get promptLengthenDeltaAngle;

  /// Command prompt (LENGTHEN Percent).
  ///
  /// In en, this message translates to:
  /// **'Enter percentage of present length'**
  String get promptLengthenPercent;

  /// Command prompt (LENGTHEN Total).
  ///
  /// In en, this message translates to:
  /// **'Enter total length'**
  String get promptLengthenTotal;

  /// Command prompt (LENGTHEN Total Angle), for arcs.
  ///
  /// In en, this message translates to:
  /// **'Enter total angle'**
  String get promptLengthenTotalAngle;

  /// Result of clicking an object in LENGTHEN. {length} carries its unit.
  ///
  /// In en, this message translates to:
  /// **'Length {length}'**
  String noteLength(String length);

  /// Result of clicking an arc in LENGTHEN.
  ///
  /// In en, this message translates to:
  /// **'Length {length}, included angle {angle}'**
  String noteArcLength(String length, String angle);

  /// LENGTHEN: an arc would be a whole circle, or nothing would be left.
  ///
  /// In en, this message translates to:
  /// **'The object can\'t be made that length'**
  String get noteLengthenFailed;

  /// LENGTHEN: the object clicked is closed or of another kind.
  ///
  /// In en, this message translates to:
  /// **'Only lines, arcs and open polylines can be lengthened'**
  String get noteLengthenUnsupported;

  /// LENGTHEN with the Angle option: the object clicked is not an arc.
  ///
  /// In en, this message translates to:
  /// **'Only arcs can be lengthened by angle'**
  String get noteLengthenArcsOnly;

  /// Command prompt (DIVIDE).
  ///
  /// In en, this message translates to:
  /// **'Select object to divide'**
  String get promptDivideSelect;

  /// Command prompt (DIVIDE).
  ///
  /// In en, this message translates to:
  /// **'Enter number of segments'**
  String get promptDivideCount;

  /// Command prompt (MEASURE).
  ///
  /// In en, this message translates to:
  /// **'Select object to measure'**
  String get promptMeasureSelect;

  /// Command prompt (MEASURE): distance between the points.
  ///
  /// In en, this message translates to:
  /// **'Enter length of segment'**
  String get promptMeasureStep;

  /// DIVIDE and MEASURE: the object clicked has no length.
  ///
  /// In en, this message translates to:
  /// **'Points can\'t be placed along that object'**
  String get noteDivideUnsupported;

  /// DIVIDE and MEASURE: how many points were added.
  ///
  /// In en, this message translates to:
  /// **'Points added: {count}'**
  String notePointsAdded(int count);

  /// Command prompt (ALIGN): a point on the objects.
  ///
  /// In en, this message translates to:
  /// **'Specify first source point'**
  String get promptAlignFrom1;

  /// Command prompt (ALIGN): where that point goes.
  ///
  /// In en, this message translates to:
  /// **'Specify first destination point'**
  String get promptAlignTo1;

  /// Command prompt (ALIGN). Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify second source point (Enter to only move)'**
  String get promptAlignFrom2;

  /// Command prompt (ALIGN).
  ///
  /// In en, this message translates to:
  /// **'Specify second destination point'**
  String get promptAlignTo2;

  /// Command prompt (ALIGN). Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify third source point (Enter to continue)'**
  String get promptAlignFrom3;

  /// Command prompt (ALIGN).
  ///
  /// In en, this message translates to:
  /// **'Specify third destination point'**
  String get promptAlignTo3;

  /// Command prompt (ALIGN): yes or no; No is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Scale objects to the alignment points? <No>'**
  String get promptAlignScale;

  /// Command help: MVIEW.
  ///
  /// In en, this message translates to:
  /// **'Show the model on a layout, in a viewport'**
  String get helpMview;

  /// Option of MVIEW: a viewport as big as the printable part of the paper. Typed as F.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get keywordFit;

  /// Command history when MVIEW is started in model space.
  ///
  /// In en, this message translates to:
  /// **'Viewports go on a layout. Open a layout first.'**
  String get noteViewportOnLayout;

  /// Command and menu item: select every object like the ones selected (SELECTSIMILAR).
  ///
  /// In en, this message translates to:
  /// **'Select similar'**
  String get commandSelectSimilar;

  /// Command and menu item: hide everything but the selected objects (ISOLATEOBJECTS).
  ///
  /// In en, this message translates to:
  /// **'Isolate objects'**
  String get commandIsolateObjects;

  /// Command and menu item: hide the selected objects (HIDEOBJECTS).
  ///
  /// In en, this message translates to:
  /// **'Hide objects'**
  String get commandHideObjects;

  /// Command and menu item: show the objects hidden one by one (UNISOLATEOBJECTS).
  ///
  /// In en, this message translates to:
  /// **'Show hidden objects'**
  String get commandShowHidden;

  /// What SELECTSIMILAR does.
  ///
  /// In en, this message translates to:
  /// **'Select objects like the ones picked'**
  String get helpSelectSimilar;

  /// What ISOLATEOBJECTS does.
  ///
  /// In en, this message translates to:
  /// **'Hide everything but the objects picked'**
  String get helpIsolateObjects;

  /// What LAYISO does.
  ///
  /// In en, this message translates to:
  /// **'Show only the layers of the objects picked'**
  String get helpLayiso;

  /// What LAYUNISO does. LAYISO is a command name.
  ///
  /// In en, this message translates to:
  /// **'Bring back the layers LAYISO hid or locked'**
  String get helpLayuniso;

  /// What LAYOFF does.
  ///
  /// In en, this message translates to:
  /// **'Turn off the layers of the objects picked'**
  String get helpLayoff;

  /// Option: change how the command works.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get keywordSettings;

  /// Option of LAYISO: turn the other layers off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get keywordOff;

  /// Prompt of SELECTSIMILAR settings: objects must be of the same type and share these properties (a list, or - for none).
  ///
  /// In en, this message translates to:
  /// **'Same type and: {properties}'**
  String promptSimilarBy(String properties);

  /// Prompt of LAYISO settings: whether other layers are turned off or locked.
  ///
  /// In en, this message translates to:
  /// **'Other layers'**
  String get promptLayisoOthers;

  /// Said when there is nothing to show again.
  ///
  /// In en, this message translates to:
  /// **'No objects are hidden'**
  String get noteNothingHidden;

  /// Said by LAYUNISO when LAYISO changed no layers.
  ///
  /// In en, this message translates to:
  /// **'No layers to bring back'**
  String get noteNoIsolatedLayers;

  /// Option of SELECTSIMILAR: compare layers.
  ///
  /// In en, this message translates to:
  /// **'Layer'**
  String get keywordLayer;

  /// Option of SELECTSIMILAR: compare colors.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get keywordColor;

  /// Option of SELECTSIMILAR: compare linetypes.
  ///
  /// In en, this message translates to:
  /// **'Linetype'**
  String get keywordLinetype;

  /// Option of SELECTSIMILAR: compare lineweights.
  ///
  /// In en, this message translates to:
  /// **'Lineweight'**
  String get keywordLineweight;

  /// Option of SELECTSIMILAR: compare names of blocks and images.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get keywordName;

  /// Option of LAYISO: lock the other layers.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get keywordLock;

  /// Command name in Undo labels (DONUT: a filled ring).
  ///
  /// In en, this message translates to:
  /// **'Donut'**
  String get commandDonut;

  /// Help for SPLINE.
  ///
  /// In en, this message translates to:
  /// **'Smooth curve through points'**
  String get helpSpline;

  /// Help for XLINE.
  ///
  /// In en, this message translates to:
  /// **'Construction line without ends'**
  String get helpXline;

  /// Help for RAY.
  ///
  /// In en, this message translates to:
  /// **'Line that starts at a point and never ends'**
  String get helpRay;

  /// Help for DONUT.
  ///
  /// In en, this message translates to:
  /// **'Filled ring or disc'**
  String get helpDonut;

  /// Help for LIST.
  ///
  /// In en, this message translates to:
  /// **'Tell the layer, position and size of objects'**
  String get helpList;

  /// Help for ID.
  ///
  /// In en, this message translates to:
  /// **'Tell the coordinates of a point'**
  String get helpId;

  /// Command list: what CAL, the calculator, does.
  ///
  /// In en, this message translates to:
  /// **'Work out a sum'**
  String get helpCal;

  /// Command prompt (CAL): a calculation such as 1200/2-15.
  ///
  /// In en, this message translates to:
  /// **'Type a sum'**
  String get promptExpression;

  /// XLINE option: level lines.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get keywordHorizontal;

  /// XLINE option: upright lines.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get keywordVertical;

  /// XLINE option: a line that halves an angle.
  ///
  /// In en, this message translates to:
  /// **'Bisect'**
  String get keywordBisect;

  /// XLINE Offset option: go through a point instead of keeping a distance.
  ///
  /// In en, this message translates to:
  /// **'Through'**
  String get keywordThrough;

  /// SPLINE option: choose between fit and control points.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get keywordMethod;

  /// SPLINE Method option: the curve passes through the points.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get keywordFitPoints;

  /// SPLINE Method option: control points pull the curve.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get keywordControl;

  /// Command prompt (XLINE, RAY).
  ///
  /// In en, this message translates to:
  /// **'Specify through point'**
  String get promptThroughPoint;

  /// Command prompt (XLINE Angle). 0 is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Enter angle of line <0>'**
  String get promptXlineAngle;

  /// Command prompt (XLINE Offset, and Angle Reference): click a straight line.
  ///
  /// In en, this message translates to:
  /// **'Select a straight line'**
  String get promptSelectLine;

  /// Command prompt (XLINE Bisect): the corner of the angle.
  ///
  /// In en, this message translates to:
  /// **'Specify angle vertex point'**
  String get promptAngleVertex;

  /// Command prompt (XLINE Bisect): a point on the first side of the angle.
  ///
  /// In en, this message translates to:
  /// **'Specify angle start point'**
  String get promptAngleStart;

  /// Command prompt (XLINE Bisect): a point on the second side of the angle.
  ///
  /// In en, this message translates to:
  /// **'Specify angle end point'**
  String get promptAngleEnd;

  /// Command prompt (XLINE Offset). Through is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify offset distance <Through>'**
  String get promptOffsetOrThrough;

  /// XLINE: the object clicked is not a straight line.
  ///
  /// In en, this message translates to:
  /// **'That object isn\'t a straight line'**
  String get noteNotALine;

  /// Command prompt (SPLINE Method).
  ///
  /// In en, this message translates to:
  /// **'Draw through fit points or by control points?'**
  String get promptSplineMethod;

  /// Command prompt (SPLINE by control points).
  ///
  /// In en, this message translates to:
  /// **'Specify first control point'**
  String get promptFirstControlPoint;

  /// Command prompt (SPLINE by control points).
  ///
  /// In en, this message translates to:
  /// **'Specify next control point'**
  String get promptNextControlPoint;

  /// Command prompt (SPLINE): direction at the start. Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify start tangent (Enter for a natural end)'**
  String get promptStartTangent;

  /// Command prompt (SPLINE): direction at the end. Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify end tangent (Enter for a natural end)'**
  String get promptEndTangent;

  /// Command prompt (DONUT). {diameter} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify inside diameter <{diameter}>'**
  String promptDonutInner(String diameter);

  /// Command prompt (DONUT). {diameter} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify outside diameter <{diameter}>'**
  String promptDonutOuter(String diameter);

  /// Command prompt (DONUT). Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Specify center of donut (Enter to finish)'**
  String get promptDonutCenter;

  /// LIST: how many objects were selected and the length of all together.
  ///
  /// In en, this message translates to:
  /// **'Objects: {count}, total length {length}'**
  String noteListTotal(int count, String length);

  /// Help for DIMRADIUS.
  ///
  /// In en, this message translates to:
  /// **'Radius of a circle or arc'**
  String get helpDimradius;

  /// Help for DIMDIAMETER.
  ///
  /// In en, this message translates to:
  /// **'Diameter of a circle or arc'**
  String get helpDimdiameter;

  /// Help for DIMANGULAR.
  ///
  /// In en, this message translates to:
  /// **'Angle between lines, of an arc or at a vertex'**
  String get helpDimangular;

  /// Help for DIMORDINATE (coordinates measured from the drawing's origin).
  ///
  /// In en, this message translates to:
  /// **'X or Y coordinate of a point'**
  String get helpDimordinate;

  /// Help for DIMCONTINUE.
  ///
  /// In en, this message translates to:
  /// **'Dimensions in a row from the last one'**
  String get helpDimcontinue;

  /// Help for DIMBASELINE.
  ///
  /// In en, this message translates to:
  /// **'Dimensions from the same start as the last one'**
  String get helpDimbaseline;

  /// DIMLINEAR option: a dimension parallel to its two points.
  ///
  /// In en, this message translates to:
  /// **'Aligned'**
  String get keywordAligned;

  /// DIMLINEAR option: a dimension of an angle.
  ///
  /// In en, this message translates to:
  /// **'Angular'**
  String get keywordAngular;

  /// DIMLINEAR option: a dimension of the X or Y coordinate of a point.
  ///
  /// In en, this message translates to:
  /// **'Ordinate'**
  String get keywordOrdinate;

  /// DIMLINEAR option: carry on from the last dimension, end to end.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get keywordContinue;

  /// DIMLINEAR option: dimensions that share one start and are stacked outwards.
  ///
  /// In en, this message translates to:
  /// **'Baseline'**
  String get keywordBaseline;

  /// DIMCONTINUE option: pick the dimension to go on from.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get keywordSelect;

  /// DIMORDINATE option: measure the X coordinate.
  ///
  /// In en, this message translates to:
  /// **'X coordinate'**
  String get keywordXdatum;

  /// DIMORDINATE option: measure the Y coordinate.
  ///
  /// In en, this message translates to:
  /// **'Y coordinate'**
  String get keywordYdatum;

  /// Command prompt (DIMRADIUS, DIMDIAMETER).
  ///
  /// In en, this message translates to:
  /// **'Select arc or circle'**
  String get promptDimArc;

  /// Command prompt (DIMANGULAR).
  ///
  /// In en, this message translates to:
  /// **'Select arc, circle or line (Enter to give a vertex)'**
  String get promptDimAngle;

  /// Command prompt (DIMANGULAR), after a first line was picked.
  ///
  /// In en, this message translates to:
  /// **'Select second line'**
  String get promptDimSecondLine;

  /// Command prompt (DIMANGULAR).
  ///
  /// In en, this message translates to:
  /// **'Specify angle vertex'**
  String get promptDimVertex;

  /// Command prompt (DIMANGULAR): a point on the first side of the angle.
  ///
  /// In en, this message translates to:
  /// **'Specify first angle endpoint'**
  String get promptDimAngleFirst;

  /// Command prompt (DIMANGULAR): a point on the second side of the angle.
  ///
  /// In en, this message translates to:
  /// **'Specify second angle endpoint'**
  String get promptDimAngleSecond;

  /// Command prompt (DIMANGULAR): where the curved dimension line goes.
  ///
  /// In en, this message translates to:
  /// **'Specify dimension arc location'**
  String get promptDimArcLocation;

  /// Command prompt (DIMORDINATE).
  ///
  /// In en, this message translates to:
  /// **'Specify the point to measure'**
  String get promptDimFeature;

  /// Command prompt (DIMORDINATE): where the line from the point to its text ends.
  ///
  /// In en, this message translates to:
  /// **'Specify leader endpoint'**
  String get promptDimLeaderEnd;

  /// Command prompt (DIMCONTINUE, DIMBASELINE), after the Select option.
  ///
  /// In en, this message translates to:
  /// **'Select the dimension to go on from, near the end to use'**
  String get promptDimSelect;

  /// Command line note (DIMRADIUS, DIMDIAMETER) when something else was picked.
  ///
  /// In en, this message translates to:
  /// **'Pick an arc or a circle.'**
  String get noteDimArc;

  /// Command line note (DIMANGULAR) when something else was picked.
  ///
  /// In en, this message translates to:
  /// **'Pick an arc, a circle or a line.'**
  String get noteDimAngle;

  /// Command line note (DIMANGULAR) when the second object picked isn't a line.
  ///
  /// In en, this message translates to:
  /// **'Pick a line.'**
  String get noteDimLine;

  /// Command line note (DIMANGULAR).
  ///
  /// In en, this message translates to:
  /// **'Those lines are parallel, so there is no angle between them.'**
  String get noteDimParallel;

  /// Command line note (DIMCONTINUE, DIMBASELINE).
  ///
  /// In en, this message translates to:
  /// **'There is no dimension to go on from yet.'**
  String get noteDimNone;

  /// Command line note (DIMCONTINUE, DIMBASELINE) when such a dimension was picked.
  ///
  /// In en, this message translates to:
  /// **'Radius and diameter dimensions can\'t be continued.'**
  String get noteDimContinue;

  /// Command name in Undo labels (PEDIT).
  ///
  /// In en, this message translates to:
  /// **'Edit polyline'**
  String get commandPedit;

  /// Help for PEDIT.
  ///
  /// In en, this message translates to:
  /// **'Edit a polyline: join, width, corners, curves'**
  String get helpPedit;

  /// PEDIT option: take away the segment that closes the polyline.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get keywordOpen;

  /// PEDIT option: make all segments straight.
  ///
  /// In en, this message translates to:
  /// **'Decurve'**
  String get keywordDecurve;

  /// PEDIT option: swap start and end.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get keywordReverse;

  /// PEDIT option.
  ///
  /// In en, this message translates to:
  /// **'Add vertex'**
  String get keywordAddVertex;

  /// PEDIT option.
  ///
  /// In en, this message translates to:
  /// **'Remove vertex'**
  String get keywordRemoveVertex;

  /// PEDIT option: edit several polylines at once.
  ///
  /// In en, this message translates to:
  /// **'Multiple'**
  String get keywordMultiple;

  /// Command prompt (PEDIT): click the object to edit.
  ///
  /// In en, this message translates to:
  /// **'Select a polyline, line or arc'**
  String get promptPedit;

  /// Command prompt (PEDIT): the options are shown beside it. Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Choose what to change (Enter to finish)'**
  String get promptPeditOption;

  /// Command prompt (PEDIT Width).
  ///
  /// In en, this message translates to:
  /// **'Specify new width for all segments'**
  String get promptPeditWidth;

  /// Command prompt (PEDIT Add vertex). Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Click the polyline where to add a vertex (Enter when done)'**
  String get promptAddVertex;

  /// Command prompt (PEDIT Add vertex), after the click on the polyline.
  ///
  /// In en, this message translates to:
  /// **'Specify location for the new vertex'**
  String get promptPlaceVertex;

  /// Command prompt (PEDIT Remove vertex). Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Click a vertex to remove (Enter when done)'**
  String get promptRemoveVertex;

  /// PEDIT: nothing selected can be edited.
  ///
  /// In en, this message translates to:
  /// **'Only polylines, lines and arcs can be edited this way'**
  String get notePeditUnsupported;

  /// PEDIT Fit or Spline on a polyline with two points.
  ///
  /// In en, this message translates to:
  /// **'A curve needs at least three points'**
  String get notePeditNoCurve;

  /// PEDIT Remove vertex: too few would be left.
  ///
  /// In en, this message translates to:
  /// **'The polyline needs its remaining vertices'**
  String get noteVertexNeeded;

  /// Object snap: the point where a line from the last point touches a curve.
  ///
  /// In en, this message translates to:
  /// **'Tangent'**
  String get osnapTangent;

  /// Option in the list of snaps for the next point: do not snap.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get osnapNone;

  /// Said when the snap asked for is not at the place clicked. {snap} is its name.
  ///
  /// In en, this message translates to:
  /// **'Not found here: {snap}'**
  String noteNoSnap(String snap);

  /// Said after typing x,y,z: drawing is flat, so only x and y were used.
  ///
  /// In en, this message translates to:
  /// **'The Z value was ignored'**
  String get noteHeightIgnored;

  /// Command help: MSPACE.
  ///
  /// In en, this message translates to:
  /// **'Work on the model in a viewport of the layout'**
  String get helpMspace;

  /// Command help: PSPACE.
  ///
  /// In en, this message translates to:
  /// **'Go back from a viewport to the layout'**
  String get helpPspace;

  /// Command history when MSPACE is started and there is no viewport on the layout, or no layout is open. MVIEW is a command name and stays as it is.
  ///
  /// In en, this message translates to:
  /// **'This layout has no viewport to work in. Draw one with MVIEW.'**
  String get noteNoViewport;

  /// Layer menu while working in a viewport: hides the layer in that viewport only.
  ///
  /// In en, this message translates to:
  /// **'Freeze in this viewport'**
  String get freezeInViewport;

  /// Layer menu while working in a viewport: shows a layer that was hidden in that viewport only.
  ///
  /// In en, this message translates to:
  /// **'Thaw in this viewport'**
  String get thawInViewport;

  /// DIMLINEAR option: choose or edit the dimension style.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get keywordStyle;

  /// Button that adds a layout (a sheet of paper that shows the model), and the name of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'New layout'**
  String get newLayout;

  /// Layout menu: makes a copy of the layout with everything on it. Also the name of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Copy layout'**
  String get copyLayout;

  /// Layout menu, title of its dialog, and the name of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Rename layout'**
  String get renameLayout;

  /// Layout menu: removes the layout and what is drawn on it. Also the name of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Delete layout'**
  String get deleteLayout;

  /// Layout menu, title of its dialog (paper size and orientation), and the name of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Page setup'**
  String get pageSetup;

  /// Tooltip of the arrow on the tab of the open layout, which opens the layout menu.
  ///
  /// In en, this message translates to:
  /// **'Layout options'**
  String get layoutMenu;

  /// Error under the name field when renaming a layout.
  ///
  /// In en, this message translates to:
  /// **'A layout with that name exists'**
  String get layoutNameTaken;

  /// Error under the name field when renaming a layout. Keep the listed characters as they are.
  ///
  /// In en, this message translates to:
  /// **'A name can\'t be longer than 255 characters or contain any of < > / \\ \" : ; ? * | , = `'**
  String get layoutNameInvalid;

  /// Command name in Undo labels (REVCLOUD: a cloud drawn round a change).
  ///
  /// In en, this message translates to:
  /// **'Revision cloud'**
  String get commandCloud;

  /// Command name in Undo labels (OVERKILL).
  ///
  /// In en, this message translates to:
  /// **'Remove duplicates'**
  String get commandOverkill;

  /// Command name in Undo labels (PURGE).
  ///
  /// In en, this message translates to:
  /// **'Purge'**
  String get commandPurge;

  /// Help for REVCLOUD.
  ///
  /// In en, this message translates to:
  /// **'Revision cloud round a change'**
  String get helpCloud;

  /// Help for OVERKILL.
  ///
  /// In en, this message translates to:
  /// **'Remove duplicate and overlapping objects'**
  String get helpOverkill;

  /// Help for PURGE.
  ///
  /// In en, this message translates to:
  /// **'Remove blocks, layers and styles that nothing uses'**
  String get helpPurge;

  /// REVCLOUD option: how long the arcs are.
  ///
  /// In en, this message translates to:
  /// **'Arc length'**
  String get keywordArcLength;

  /// REVCLOUD option: round a rectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangular'**
  String get keywordRectangular;

  /// REVCLOUD option: round picked corners.
  ///
  /// In en, this message translates to:
  /// **'Polygonal'**
  String get keywordPolygonal;

  /// PURGE option, also followed by a number: Blocks 3.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get keywordBlocks;

  /// PURGE option, also followed by a number.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get keywordLayers;

  /// PURGE option, also followed by a number.
  ///
  /// In en, this message translates to:
  /// **'Linetypes'**
  String get keywordLinetypes;

  /// PURGE option, also followed by a number.
  ///
  /// In en, this message translates to:
  /// **'Text styles'**
  String get keywordTextStyles;

  /// PURGE option, also followed by a number.
  ///
  /// In en, this message translates to:
  /// **'Dimension styles'**
  String get keywordDimStyles;

  /// Command prompt (REVCLOUD Arc length). {length} is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify arc length <{length}>'**
  String promptCloudArc(String length);

  /// Command prompt (REVCLOUD Object): click what becomes a cloud.
  ///
  /// In en, this message translates to:
  /// **'Select the object to turn into a cloud'**
  String get promptCloudObject;

  /// Command prompt (PURGE): the options are shown beside it. Enter is the key.
  ///
  /// In en, this message translates to:
  /// **'Choose what to remove (Enter to finish)'**
  String get promptPurge;

  /// REVCLOUD: the object clicked can't become a cloud.
  ///
  /// In en, this message translates to:
  /// **'That object can\'t be turned into a cloud'**
  String get noteCloudUnsupported;

  /// OVERKILL found nothing.
  ///
  /// In en, this message translates to:
  /// **'No duplicate or overlapping objects found'**
  String get noteNoDuplicates;

  /// OVERKILL: how many copies were removed, and how many lines and arcs became part of a longer one.
  ///
  /// In en, this message translates to:
  /// **'Duplicates removed: {duplicates}, joined into others: {joined}'**
  String noteOverkill(int duplicates, int joined);

  /// PURGE found nothing to remove.
  ///
  /// In en, this message translates to:
  /// **'Nothing unused to remove'**
  String get noteNothingUnused;

  /// PURGE: what nothing uses. {list} is like: Blocks 3, Layers 2.
  ///
  /// In en, this message translates to:
  /// **'Unused: {list}'**
  String noteUnused(String list);

  /// PURGE: what was removed. {list} is like: Blocks 3, Layers 2.
  ///
  /// In en, this message translates to:
  /// **'Removed: {list}'**
  String notePurged(String list);

  /// Command prompt (DIVIDE and MEASURE with blocks), a question with Yes and No. Yes is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Turn the blocks to follow the object? <Yes>'**
  String get promptBlocksAlong;

  /// DIVIDE and MEASURE: how many blocks were put on the object.
  ///
  /// In en, this message translates to:
  /// **'Blocks added: {count}'**
  String noteBlocksAdded(int count);

  /// Name of the VPCLIP command, which cuts a viewport to a shape other than a rectangle, and of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Clip viewport'**
  String get commandClipViewport;

  /// Command help: VPCLIP.
  ///
  /// In en, this message translates to:
  /// **'Cut a viewport to another shape'**
  String get helpVpclip;

  /// VPCLIP: click the viewport to cut.
  ///
  /// In en, this message translates to:
  /// **'Select a viewport'**
  String get promptViewport;

  /// VPCLIP and MVIEW: click the object whose shape the viewport takes.
  ///
  /// In en, this message translates to:
  /// **'Select a closed object for the edge of the viewport'**
  String get promptViewportShape;

  /// Command history when the object picked in VPCLIP or MVIEW can't be the edge of a viewport.
  ///
  /// In en, this message translates to:
  /// **'A viewport can be cut to a closed polyline, circle, ellipse or spline that lies flat on the sheet.'**
  String get noteViewportShape;

  /// Option of VPCLIP: takes the shape away, so the viewport is a rectangle again. Typed as D.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get keywordDelete;

  /// Prompt of LEADER for its first point.
  ///
  /// In en, this message translates to:
  /// **'Specify what the arrow points at'**
  String get promptLeaderStart;

  /// Prompt of LEADER once it has a line.
  ///
  /// In en, this message translates to:
  /// **'Specify next point (Enter to type the note)'**
  String get promptLeaderNext;

  /// Prompt of LEADER for the text at the end of its line.
  ///
  /// In en, this message translates to:
  /// **'Enter the note (Enter for none)'**
  String get promptLeaderText;

  /// Help for LEADER.
  ///
  /// In en, this message translates to:
  /// **'Arrow with a note'**
  String get helpLeader;

  /// Command prompt (FILLET and CHAMFER, Polyline option), and the note when something else is picked.
  ///
  /// In en, this message translates to:
  /// **'Select a 2D polyline'**
  String get promptPolyline2d;

  /// FILLET and CHAMFER on a whole polyline: how many corners were changed, and how many could not be because the segments are too short.
  ///
  /// In en, this message translates to:
  /// **'Corners changed: {done}, left as they were: {left}'**
  String noteCornersCut(int done, int left);

  /// Note when CHAMFER is used on another kind of object. CHAMFER is the command's name.
  ///
  /// In en, this message translates to:
  /// **'CHAMFER works on lines, and on two segments of one 2D polyline.'**
  String get noteChamferUnsupported;

  /// Command option (RECTANG): give the area of the rectangle.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get keywordArea;

  /// Command option (RECTANG): give the width and height of the rectangle.
  ///
  /// In en, this message translates to:
  /// **'Dimensions'**
  String get keywordDimensions;

  /// Command prompt (RECTANG): how wide the lines of the rectangle are drawn. The value in <> is what Enter keeps.
  ///
  /// In en, this message translates to:
  /// **'Specify line width <{width}>'**
  String promptLineWidth(String width);

  /// Command prompt (RECTANG, Area option), in square drawing units.
  ///
  /// In en, this message translates to:
  /// **'Enter area of the rectangle'**
  String get promptRectArea;

  /// Command prompt (RECTANG): the size from left to right, not the line width.
  ///
  /// In en, this message translates to:
  /// **'Specify width of the rectangle'**
  String get promptRectWidth;

  /// Command prompt (RECTANG): the size from bottom to top.
  ///
  /// In en, this message translates to:
  /// **'Specify height of the rectangle'**
  String get promptRectHeight;

  /// Command prompt (RECTANG): the size is known, and a click tells which side of the first corner the rectangle lies on.
  ///
  /// In en, this message translates to:
  /// **'Click on the side of the corner where the rectangle goes'**
  String get promptRectSide;

  /// Command option (CIRCLE): a circle with a given radius that touches two objects. Typed as T.
  ///
  /// In en, this message translates to:
  /// **'2 tangents, radius'**
  String get keywordTwoTangents;

  /// Command option (CIRCLE): the circle that touches three objects. Typed as 3T.
  ///
  /// In en, this message translates to:
  /// **'3 tangents'**
  String get keywordThreeTangents;

  /// Command prompt (CIRCLE, Ttr and 3T options).
  ///
  /// In en, this message translates to:
  /// **'Select first object the circle touches'**
  String get promptTangentFirst;

  /// Command prompt (CIRCLE, Ttr and 3T options).
  ///
  /// In en, this message translates to:
  /// **'Select second object the circle touches'**
  String get promptTangentSecond;

  /// Command prompt (CIRCLE, 3T option).
  ///
  /// In en, this message translates to:
  /// **'Select third object the circle touches'**
  String get promptTangentThird;

  /// Command prompt (CIRCLE, Ttr option). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify radius of circle <{radius}>'**
  String promptTangentRadius(String radius);

  /// Note when a circle is to touch an object of another kind.
  ///
  /// In en, this message translates to:
  /// **'A circle can touch lines, arcs, circles and 2D polylines.'**
  String get noteTangentUnsupported;

  /// Note when no circle touches all the picked objects.
  ///
  /// In en, this message translates to:
  /// **'No such circle touches these objects.'**
  String get noteNoTangentCircle;

  /// Name of the EXTRUDE command and of the solid it makes: an outline raised straight up.
  ///
  /// In en, this message translates to:
  /// **'Extrude'**
  String get commandExtrude;

  /// Name of the REVOLVE command and of the solid it makes: an outline turned about an axis.
  ///
  /// In en, this message translates to:
  /// **'Revolve'**
  String get commandRevolve;

  /// Name of the SWEEP command and of the solid it makes: an outline taken along a path.
  ///
  /// In en, this message translates to:
  /// **'Sweep'**
  String get commandSweep;

  /// Name of the LOFT command and of the solid it makes: from one outline to others above it.
  ///
  /// In en, this message translates to:
  /// **'Loft'**
  String get commandLoft;

  /// Command list: what EXTRUDE does.
  ///
  /// In en, this message translates to:
  /// **'Make a solid by raising an outline'**
  String get helpExtrude;

  /// Command list: what REVOLVE does.
  ///
  /// In en, this message translates to:
  /// **'Make a solid by turning an outline about an axis'**
  String get helpRevolve;

  /// Command list: what SWEEP does.
  ///
  /// In en, this message translates to:
  /// **'Make a solid by taking an outline along a path'**
  String get helpSweep;

  /// Command list: what LOFT does.
  ///
  /// In en, this message translates to:
  /// **'Make a solid between outlines above each other'**
  String get helpLoft;

  /// Command option (EXTRUDE) and size of a solid: the angle its sides lean inwards by.
  ///
  /// In en, this message translates to:
  /// **'Taper'**
  String get keywordTaper;

  /// Command prompt (EXTRUDE). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify height of extrusion <{height}>'**
  String promptExtrudeHeight(String height);

  /// Command prompt (EXTRUDE): how much the sides lean inwards. The value in <> is what Enter keeps.
  ///
  /// In en, this message translates to:
  /// **'Specify angle of taper <{angle}>'**
  String promptTaperAngle(String angle);

  /// Command prompt (REVOLVE).
  ///
  /// In en, this message translates to:
  /// **'Specify start of axis'**
  String get promptAxisStart;

  /// Command prompt (REVOLVE).
  ///
  /// In en, this message translates to:
  /// **'Specify end of axis'**
  String get promptAxisEnd;

  /// Command prompt (REVOLVE, Object option), and the note when something else is picked.
  ///
  /// In en, this message translates to:
  /// **'Select a line as axis'**
  String get promptAxisObject;

  /// Command prompt (REVOLVE). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify angle of revolution <{angle}>'**
  String promptRevolveAngle(String angle);

  /// Command prompt (SWEEP).
  ///
  /// In en, this message translates to:
  /// **'Select the path to sweep along'**
  String get promptSweepPath;

  /// Note when SWEEP is given another kind of object as its path.
  ///
  /// In en, this message translates to:
  /// **'A path can be a line, a curve, a helix or a 2D polyline. 3D polylines and sloping lines don\'t work yet.'**
  String get notePathUnsupported;

  /// Command prompt (LOFT), repeated until Enter. The first outline is at the bottom.
  ///
  /// In en, this message translates to:
  /// **'Select closed outlines from the bottom up (Enter when done)'**
  String get promptLoftSection;

  /// Command prompt (LOFT, Point option): the solid comes to a point there.
  ///
  /// In en, this message translates to:
  /// **'Specify point where the solid ends'**
  String get promptLoftTip;

  /// Command prompt (LOFT): the distance from the outline before. The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify height of outline {number} above the one before <{distance}>'**
  String promptLoftHeight(String number, String distance);

  /// Note when what is picked has no closed outline to make a solid from.
  ///
  /// In en, this message translates to:
  /// **'A closed outline is needed: a circle, a closed polyline, or lines and arcs that meet.'**
  String get noteNeedsOutline;

  /// Note when a solid can't be made. The reason is a sentence in English.
  ///
  /// In en, this message translates to:
  /// **'The solid can\'t be made: {reason}'**
  String noteSolidFailed(String reason);

  /// Name of the UNION command, which joins solids.
  ///
  /// In en, this message translates to:
  /// **'Union'**
  String get commandUnion;

  /// Name of the SUBTRACT command, which cuts solids away from others.
  ///
  /// In en, this message translates to:
  /// **'Subtract'**
  String get commandSubtract;

  /// Name of the INTERSECT command, which keeps what solids have in common.
  ///
  /// In en, this message translates to:
  /// **'Intersect'**
  String get commandIntersect;

  /// Command list: what UNION does.
  ///
  /// In en, this message translates to:
  /// **'Join solids into one'**
  String get helpUnion;

  /// Command list: what SUBTRACT does.
  ///
  /// In en, this message translates to:
  /// **'Cut solids away from others'**
  String get helpSubtract;

  /// Command list: what INTERSECT does.
  ///
  /// In en, this message translates to:
  /// **'Keep only what solids have in common'**
  String get helpIntersect;

  /// Command prompt (UNION, INTERSECT).
  ///
  /// In en, this message translates to:
  /// **'Select solids to combine (Enter when done)'**
  String get promptSolidsToCombine;

  /// Command prompt (SUBTRACT), the second: the solids that go.
  ///
  /// In en, this message translates to:
  /// **'Select solids to cut away (Enter when done)'**
  String get promptSolidsToCutAway;

  /// Note when too few solids were selected.
  ///
  /// In en, this message translates to:
  /// **'Not enough solids were selected.'**
  String get noteNeedsSolids;

  /// Note when some of what was selected can't be combined. The count is how many.
  ///
  /// In en, this message translates to:
  /// **'Left out: {count}. Sheet metal, mirrored or stretched parts and other objects can\'t be combined.'**
  String noteNotSolids(int count);

  /// Said when a point is clicked while the drawing is turned in space so far that its plane shows as a line.
  ///
  /// In en, this message translates to:
  /// **'Turn the view a little: the drawing plane is seen from its edge'**
  String get noteSeenFromEdge;

  /// Layer list menu.
  ///
  /// In en, this message translates to:
  /// **'Show all layers'**
  String get showAllLayers;

  /// Layer list menu.
  ///
  /// In en, this message translates to:
  /// **'Hide all layers'**
  String get hideAllLayers;

  /// Prompt of the SUBTRACT command for what to cut from: solids, or one sheet metal part.
  ///
  /// In en, this message translates to:
  /// **'Select solids or a sheet metal part to cut from (Enter when done)'**
  String get promptPartsToCutFrom;

  /// Note when a sheet metal part was picked together with others to cut from.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal is cut one part at a time. The other parts were left out.'**
  String get noteSheetAlone;

  /// Undo label for SCANALIGN, which puts a 3D scan level and square
  ///
  /// In en, this message translates to:
  /// **'Line up scan'**
  String get commandScanAlign;

  /// Description of the SCANALIGN command in the command list
  ///
  /// In en, this message translates to:
  /// **'Put a 3D scan level, square and at zero'**
  String get helpScanAlign;

  /// SCANALIGN prompt, first step
  ///
  /// In en, this message translates to:
  /// **'Click the floor or another surface to make level, or press Enter to skip'**
  String get promptScanLevel;

  /// SCANALIGN prompt, second step
  ///
  /// In en, this message translates to:
  /// **'Click a wall or side to set square to X and Y, or press Enter to skip'**
  String get promptScanSquare;

  /// SCANALIGN prompt, last step
  ///
  /// In en, this message translates to:
  /// **'Click a point to put at X 0, Y 0, or press Enter to finish'**
  String get promptScanZero;

  /// SCANALIGN prompt while it works out by itself how the scan lies
  ///
  /// In en, this message translates to:
  /// **'Looking for the floor and walls…'**
  String get promptScanLooking;

  /// Command option label (SCANALIGN): finds the floor and walls by itself. The English first letter A still selects it.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get keywordAutomatic;

  /// Command line note: a command for scans was used where there is none
  ///
  /// In en, this message translates to:
  /// **'Click a 3D scan, in the 3D view'**
  String get noteNeedsScan;

  /// Command line note: SCANALIGN was given a place on a scan that is not flat
  ///
  /// In en, this message translates to:
  /// **'No flat surface found there'**
  String get noteScanNotFlat;

  /// Command line note: SCANALIGN wants a wall but a floor was clicked
  ///
  /// In en, this message translates to:
  /// **'That is level. Click something upright.'**
  String get noteScanNotUpright;

  /// Part of a measurement in 3D: how far apart the two flat surfaces are that were clicked
  ///
  /// In en, this message translates to:
  /// **'Between surfaces {length}'**
  String measureGap(String length);

  /// Help for 3DMOVE.
  ///
  /// In en, this message translates to:
  /// **'Move objects in any direction, up and down too'**
  String get helpMove3d;

  /// Help for 3DROTATE.
  ///
  /// In en, this message translates to:
  /// **'Rotate objects about an axis through a point'**
  String get helpRotate3d;

  /// Help for ROTATE3D.
  ///
  /// In en, this message translates to:
  /// **'Rotate objects about any line in space'**
  String get helpRotateAxis;

  /// Help for 3DSCALE.
  ///
  /// In en, this message translates to:
  /// **'Scale objects about a point in space'**
  String get helpScale3d;

  /// Help for MIRROR3D.
  ///
  /// In en, this message translates to:
  /// **'Mirror objects in any plane'**
  String get helpMirror3d;

  /// Help for 3DARRAY.
  ///
  /// In en, this message translates to:
  /// **'Copy objects in rows, columns and levels, or around an axis'**
  String get helpArray3d;

  /// Command prompt (ROTATE3D), after choosing which way the axis goes.
  ///
  /// In en, this message translates to:
  /// **'Specify a point on the axis'**
  String get promptAxisThrough;

  /// Command prompt (ROTATE3D): the object to take the axis from.
  ///
  /// In en, this message translates to:
  /// **'Select a line, circle or arc'**
  String get promptAxisCurve;

  /// Command prompt (3DROTATE), after the base point: a point the axis goes to, or X, Y or Z.
  ///
  /// In en, this message translates to:
  /// **'Specify the direction of the axis'**
  String get promptAxisDirection;

  /// Command prompt (3DROTATE): a typed angle, or the first of two points round the axis.
  ///
  /// In en, this message translates to:
  /// **'Specify rotation angle or start point'**
  String get promptAngleOrStart;

  /// Command prompt (MIRROR3D).
  ///
  /// In en, this message translates to:
  /// **'Specify first point on the mirror plane'**
  String get promptPlaneFirst;

  /// Command prompt (MIRROR3D).
  ///
  /// In en, this message translates to:
  /// **'Specify second point on the mirror plane'**
  String get promptPlaneSecond;

  /// Command prompt (MIRROR3D).
  ///
  /// In en, this message translates to:
  /// **'Specify third point on the mirror plane'**
  String get promptPlaneThird;

  /// Command prompt (MIRROR3D).
  ///
  /// In en, this message translates to:
  /// **'Specify a point on the plane'**
  String get promptPlaneThrough;

  /// Command prompt (MIRROR3D): the line to it is square to the plane.
  ///
  /// In en, this message translates to:
  /// **'Specify a point the plane faces'**
  String get promptPlaneFacing;

  /// Command prompt (MIRROR3D): the object to take the plane from.
  ///
  /// In en, this message translates to:
  /// **'Select a circle, arc, flat polyline or face'**
  String get promptPlaneObject;

  /// Command prompt (3DARRAY): Rectangular or Polar.
  ///
  /// In en, this message translates to:
  /// **'Specify the type of array'**
  String get promptArrayType;

  /// Command prompt (3DARRAY): how many times upwards; Enter gives 1.
  ///
  /// In en, this message translates to:
  /// **'Enter number of levels <1>'**
  String get promptArrayLevels;

  /// Command prompt (3DARRAY).
  ///
  /// In en, this message translates to:
  /// **'Specify the distance between levels'**
  String get promptArrayLevelGap;

  /// Command prompt (3DARRAY): whether copies round an axis turn with it. Yes or No.
  ///
  /// In en, this message translates to:
  /// **'Rotate the copies?'**
  String get promptArrayTurn;

  /// Said when the object clicked can't give an axis (ROTATE3D).
  ///
  /// In en, this message translates to:
  /// **'That has no axis'**
  String get noteNoAxis;

  /// Said when the object clicked can't give a plane (MIRROR3D).
  ///
  /// In en, this message translates to:
  /// **'That isn\'t flat'**
  String get noteNoPlane;

  /// Command option: along the X axis.
  ///
  /// In en, this message translates to:
  /// **'X axis'**
  String get keywordXaxis;

  /// Command option: along the Y axis.
  ///
  /// In en, this message translates to:
  /// **'Y axis'**
  String get keywordYaxis;

  /// Command option: along the Z axis, up and down.
  ///
  /// In en, this message translates to:
  /// **'Z axis'**
  String get keywordZaxis;

  /// Command option (3DMOVE): no longer kept to an axis.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get keywordFree;

  /// Command option: square to the screen, as the drawing is seen now.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get keywordView;

  /// Command option (3DARRAY): copies round an axis.
  ///
  /// In en, this message translates to:
  /// **'Polar'**
  String get keywordPolar;

  /// Undo label for SCANSLICE, which draws what a plane cuts a 3D scan in
  ///
  /// In en, this message translates to:
  /// **'Slice scan'**
  String get commandScanSlice;

  /// Description of the SCANSLICE command in the command list
  ///
  /// In en, this message translates to:
  /// **'Cut a 3D scan into lines, arcs and circles'**
  String get helpScanSlice;

  /// SCANSLICE prompt: a level cut
  ///
  /// In en, this message translates to:
  /// **'Click the scan at the height to cut it, or type the height'**
  String get promptScanSlice;

  /// SCANSLICE prompt: first point of a vertical cut
  ///
  /// In en, this message translates to:
  /// **'Click a point the upright cut goes through'**
  String get promptScanSliceFrom;

  /// SCANSLICE prompt: second point of a vertical cut
  ///
  /// In en, this message translates to:
  /// **'Click a second point for the upright cut'**
  String get promptScanSliceTo;

  /// SCANSLICE prompt, for a scan made of points only
  ///
  /// In en, this message translates to:
  /// **'Type how thick a slice of points to use, or press Enter for automatic'**
  String get promptScanThickness;

  /// SCANSLICE prompt while it works
  ///
  /// In en, this message translates to:
  /// **'Finding lines and arcs…'**
  String get promptScanCutting;

  /// Command option label (SCANSLICE): a vertical cut. The English first letter U still selects it.
  ///
  /// In en, this message translates to:
  /// **'Upright'**
  String get keywordUpright;

  /// Command option label (SCANSLICE): a horizontal cut. The English first letter L still selects it.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get keywordLevel;

  /// Command option label (SCANSLICE): how thick a slice of points counts. The English first letter T still selects it.
  ///
  /// In en, this message translates to:
  /// **'Thickness'**
  String get keywordThickness;

  /// Command line note after SCANSLICE found nothing to draw
  ///
  /// In en, this message translates to:
  /// **'No lines found there. Try another height or place.'**
  String get noteScanNothingCut;

  /// Command line note after SCANSLICE. Scan slice is the name of a layer and stays English.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 outline drawn} other{{count} outlines drawn}} on the layer Scan slice'**
  String noteScanCut(int count);

  /// Said when sheet metal parts were asked to be scaled, which would change their thickness.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal isn\'t scaled: change its dimensions instead'**
  String get noteSheetMetalSize;

  /// Note when a new dimension on a 2D view of 3D parts would show a size or an angle that isn't the real one
  ///
  /// In en, this message translates to:
  /// **'The real size between these points can\'t be told from this view, so the dimension shows a red question mark. Pick points on edges of the part, or a view that shows it from straight ahead.'**
  String get noteDimUnsure;

  /// Command history after a dimension is drawn over an isometric viewport of a layout with an end that is not on the model.
  ///
  /// In en, this message translates to:
  /// **'This view is at an angle, so the size is the one on the sheet. Pick both points on edges of the model for the true size.'**
  String get noteDimAtAngle;

  /// Name of the command HELIX, which draws a helix (the line of a spring).
  ///
  /// In en, this message translates to:
  /// **'Helix'**
  String get commandHelix;

  /// Help line for the command HELIX.
  ///
  /// In en, this message translates to:
  /// **'Draw a helix, to sweep a spring or a thread along'**
  String get helpHelix;

  /// Command prompt (HELIX): the radius at the upper end. The value in <> is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Specify top radius <{radius}>'**
  String promptHelixTopRadius(String radius);

  /// Command prompt (HELIX, Diameter option): the diameter at the upper end. The value in <> is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Specify top diameter <{diameter}>'**
  String promptHelixTopDiameter(String diameter);

  /// Command prompt (HELIX): the height of the whole helix. The value in <> is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Specify height of helix <{height}>'**
  String promptHelixHeight(String height);

  /// Command prompt (HELIX, Turns option): how many times it goes round. The value in <> is what Enter keeps.
  ///
  /// In en, this message translates to:
  /// **'Specify number of turns <{turns}>'**
  String promptHelixTurns(String turns);

  /// Command prompt (HELIX, Pitch option): how far each turn goes up. The value in <> is what Enter keeps.
  ///
  /// In en, this message translates to:
  /// **'Specify height of each turn <{pitch}>'**
  String promptHelixPitch(String pitch);

  /// Note when the height and the pitch given to HELIX make too many turns.
  ///
  /// In en, this message translates to:
  /// **'A helix can have up to 500 turns.'**
  String get noteHelixTurns;

  /// Command option (HELIX) and size of a sweep: how many times a helix goes round.
  ///
  /// In en, this message translates to:
  /// **'Turns'**
  String get keywordTurns;

  /// Command option (HELIX): how far each turn goes up.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get keywordPitch;

  /// Command option (HELIX): wind it the left-hand way.
  ///
  /// In en, this message translates to:
  /// **'Left-hand'**
  String get keywordLeftHand;

  /// Command option (HELIX): wind it the right-hand way.
  ///
  /// In en, this message translates to:
  /// **'Right-hand'**
  String get keywordRightHand;

  /// Note after moving or turning a part in 3D: parts it is fitted to are fixed in place, so it can't go there.
  ///
  /// In en, this message translates to:
  /// **'The fits don\'t allow that, so nothing moved'**
  String get noteFitsRefuse;

  /// Note after moving or turning a part in 3D: it went only as far as what it is fitted to allows.
  ///
  /// In en, this message translates to:
  /// **'The fits kept it from going all the way there'**
  String get noteFitsShort;

  /// Note after moving or turning a part in 3D: how many parts fitted to it went with it.
  ///
  /// In en, this message translates to:
  /// **'Fitted parts moved along: {count}'**
  String noteFitsAlong(int count);

  /// Note after mirroring or scaling parts that were fitted to others: they are other parts now.
  ///
  /// In en, this message translates to:
  /// **'Parts that lost their fits: {count}'**
  String noteFitsLost(int count);

  /// Name of the VPSET command, which changes the name, scale, view and lock of a viewport, and of that edit after "Undo".
  ///
  /// In en, this message translates to:
  /// **'Viewport settings'**
  String get commandViewportSettings;

  /// Command help: VPSET.
  ///
  /// In en, this message translates to:
  /// **'Name, scale, view and lock of a viewport'**
  String get helpVpset;

  /// VPSET: choose which setting of the viewport to change.
  ///
  /// In en, this message translates to:
  /// **'What to change'**
  String get promptViewportSetting;

  /// VPSET: type a name for the viewport.
  ///
  /// In en, this message translates to:
  /// **'Name of the viewport'**
  String get promptViewportName;

  /// VPSET: type the scale of the viewport.
  ///
  /// In en, this message translates to:
  /// **'Scale, such as 1:50'**
  String get promptViewportScale;

  /// VPSET: choose the side the viewport shows the model from.
  ///
  /// In en, this message translates to:
  /// **'Where to look from'**
  String get promptViewportView;

  /// Command history when VPSET is to change what a locked viewport shows.
  ///
  /// In en, this message translates to:
  /// **'The viewport is locked. Unlock it to change its scale or view.'**
  String get noteViewportLocked;

  /// Option of VPSET: shows the model in the viewport again. Typed as ON.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get keywordOn;

  /// Option of VPSET: lets the view in the viewport change again. Typed as U.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get keywordUnlock;

  /// Option of VPSET: the view that model space was last turned to. Typed as C.
  ///
  /// In en, this message translates to:
  /// **'Current 3D view'**
  String get viewCurrent;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get viewTop;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get viewBottom;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get viewFront;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get viewBack;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get viewLeft;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get viewRight;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Southwest isometric'**
  String get viewSouthwest;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Southeast isometric'**
  String get viewSoutheast;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Northeast isometric'**
  String get viewNortheast;

  /// Option of VPSET and VIEWBASE: where to look at the model from.
  ///
  /// In en, this message translates to:
  /// **'Northwest isometric'**
  String get viewNorthwest;

  /// Name of the VIEWBASE command, which draws 3D parts as a 2D view on the drawing.
  ///
  /// In en, this message translates to:
  /// **'2D view'**
  String get commandViewBase;

  /// Name of the VIEWPROJ command: another side of the parts, drawn beside a 2D view.
  ///
  /// In en, this message translates to:
  /// **'Projected view'**
  String get commandViewProj;

  /// Name of the FLATSHOT command: 3D parts drawn as plain 2D lines.
  ///
  /// In en, this message translates to:
  /// **'Flat lines'**
  String get commandFlatshot;

  /// Command list: what VIEWBASE does.
  ///
  /// In en, this message translates to:
  /// **'Draw 3D parts from one side, then the sides next to it'**
  String get helpViewBase;

  /// Command list: what VIEWPROJ does.
  ///
  /// In en, this message translates to:
  /// **'Draw the sides next to a 2D view'**
  String get helpViewProj;

  /// Command list: what FLATSHOT does.
  ///
  /// In en, this message translates to:
  /// **'Draw 3D parts as seen now, as plain lines'**
  String get helpFlatshot;

  /// Command prompt (VIEWBASE, FLATSHOT).
  ///
  /// In en, this message translates to:
  /// **'Select 3D parts, or press Enter for the whole model'**
  String get promptSelectParts;

  /// Command prompt (VIEWBASE): the options are Front, Top, Left and so on.
  ///
  /// In en, this message translates to:
  /// **'Choose the side to look at'**
  String get promptViewSide;

  /// Command prompt (VIEWBASE). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify scale of the view, such as 1:10 <{scale}>'**
  String promptViewScale(String scale);

  /// Command prompt (VIEWPROJ): the view to draw other sides beside.
  ///
  /// In en, this message translates to:
  /// **'Select a 2D view'**
  String get promptSelectView;

  /// Command prompt (VIEWBASE, FLATSHOT).
  ///
  /// In en, this message translates to:
  /// **'Specify position of the view'**
  String get promptViewPosition;

  /// Command prompt (VIEWBASE, VIEWPROJ). A projected view is another side of the same parts, in line with the first view.
  ///
  /// In en, this message translates to:
  /// **'Specify position of a projected view, or press Enter to finish'**
  String get promptProjectedView;

  /// Command note (VIEWBASE, VIEWPROJ, FLATSHOT).
  ///
  /// In en, this message translates to:
  /// **'There are no 3D parts to draw'**
  String get noteNoParts;

  /// Command note (VIEWBASE): lines behind other parts are drawn dashed.
  ///
  /// In en, this message translates to:
  /// **'Hidden lines will show'**
  String get noteHiddenLinesOn;

  /// Command note (VIEWBASE).
  ///
  /// In en, this message translates to:
  /// **'Hidden lines won\'t show'**
  String get noteHiddenLinesOff;

  /// Command note (VIEWBASE): lines where a flat side runs smoothly into a bend.
  ///
  /// In en, this message translates to:
  /// **'Tangent lines will show'**
  String get noteTangentLinesOn;

  /// Command note (VIEWBASE).
  ///
  /// In en, this message translates to:
  /// **'Tangent lines won\'t show'**
  String get noteTangentLinesOff;

  /// Command note: what was typed, such as "abc", when a scale like 1:10 was asked for.
  ///
  /// In en, this message translates to:
  /// **'{text} is not a scale'**
  String noteNotAScale(String text);

  /// Command option (VIEWBASE): choose the side to look at.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get keywordOrientation;

  /// Command option (VIEWBASE): show or leave out lines behind something.
  ///
  /// In en, this message translates to:
  /// **'Hidden lines'**
  String get keywordHidden;

  /// Command option (VIEWBASE): show or leave out lines where a flat side runs smoothly into a bend.
  ///
  /// In en, this message translates to:
  /// **'Tangent lines'**
  String get keywordTangent;

  /// Command option (VIEWBASE): third angle projection, where the view on the right shows the right side.
  ///
  /// In en, this message translates to:
  /// **'Third angle'**
  String get keywordThirdAngle;

  /// Command option (VIEWBASE): first angle projection, where the view on the right shows the left side.
  ///
  /// In en, this message translates to:
  /// **'First angle'**
  String get keywordFirstAngle;

  /// Command option: a part seen from above and the south-west.
  ///
  /// In en, this message translates to:
  /// **'SW isometric'**
  String get keywordSwIso;

  /// Command option: a part seen from above and the south-east.
  ///
  /// In en, this message translates to:
  /// **'SE isometric'**
  String get keywordSeIso;

  /// Command option: a part seen from above and the north-east.
  ///
  /// In en, this message translates to:
  /// **'NE isometric'**
  String get keywordNeIso;

  /// Command option: a part seen from above and the north-west.
  ///
  /// In en, this message translates to:
  /// **'NW isometric'**
  String get keywordNwIso;

  /// Command prompt (EXTRUDE, Direction option): first of two points that show how far sideways the far end goes.
  ///
  /// In en, this message translates to:
  /// **'Specify a point, then how far sideways the other end goes'**
  String get promptExtrudeFrom;

  /// Command prompt (EXTRUDE, Direction option): second of the two points.
  ///
  /// In en, this message translates to:
  /// **'Specify where the other end goes from that point'**
  String get promptExtrudeTo;

  /// Command prompt (EXTRUDE, Path option).
  ///
  /// In en, this message translates to:
  /// **'Select a sloping line or a curve to follow'**
  String get promptExtrudePath;

  /// Command option (EXTRUDE): follow a line or curve.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get keywordPath;

  /// Command option (LOFT): curved sides through all outlines.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get keywordSmooth;

  /// Command option (LOFT): straight sides from outline to outline.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get keywordStraight;

  /// Command option (LOFT): the sides start and end square to the outlines.
  ///
  /// In en, this message translates to:
  /// **'Square ends'**
  String get keywordNormal;

  /// Command history after an edit of the model, about dimensions on layouts that can no longer tell what they measure. They are drawn in red with a question mark for their size.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dimension on a layout no longer fits the model. It is marked in red: drag its ends to where they belong.} other{{count} dimensions on layouts no longer fit the model. They are marked in red: drag their ends to where they belong.}}'**
  String noteDimsLost(int count);

  /// Name of the VIEWSECTION command: 3D parts cut along a line and drawn as a 2D view.
  ///
  /// In en, this message translates to:
  /// **'Section view'**
  String get commandViewSection;

  /// Command list: what VIEWSECTION does.
  ///
  /// In en, this message translates to:
  /// **'Cut the parts along a line on a 2D view'**
  String get helpViewSection;

  /// Command prompt (VIEWSECTION).
  ///
  /// In en, this message translates to:
  /// **'Specify start of the cutting line'**
  String get promptSectionStart;

  /// Command prompt (VIEWSECTION).
  ///
  /// In en, this message translates to:
  /// **'Specify next point of the cutting line'**
  String get promptSectionNext;

  /// Command prompt (VIEWSECTION), for a half section.
  ///
  /// In en, this message translates to:
  /// **'Specify where the cut ends, in the middle of the parts'**
  String get promptSectionMiddle;

  /// Command prompt (VIEWSECTION): the side it is placed on is the side it looks from.
  ///
  /// In en, this message translates to:
  /// **'Specify position of the section view'**
  String get promptSectionPosition;

  /// Command option (VIEWSECTION): the cut goes right through.
  ///
  /// In en, this message translates to:
  /// **'Full section'**
  String get keywordFullSection;

  /// Command option (VIEWSECTION): the cut goes as far as the middle.
  ///
  /// In en, this message translates to:
  /// **'Half section'**
  String get keywordHalfSection;

  /// Command option (VIEWSECTION): the cutting line has steps.
  ///
  /// In en, this message translates to:
  /// **'Stepped section'**
  String get keywordSteppedSection;

  /// Undo label for SCANFIT, which makes a sheet metal part that fits a 3D scan
  ///
  /// In en, this message translates to:
  /// **'Fit part to scan'**
  String get commandScanFit;

  /// Help for SCANFIT
  ///
  /// In en, this message translates to:
  /// **'Fit an editable sheet metal part to a 3D scan of one'**
  String get helpScanFit;

  /// Name of SCANCOMPARE, which colours a 3D scan by how far it is from the parts
  ///
  /// In en, this message translates to:
  /// **'Compare scan with parts'**
  String get commandScanCompare;

  /// Help for SCANCOMPARE
  ///
  /// In en, this message translates to:
  /// **'Show in color how far a 3D scan is from the parts'**
  String get helpScanCompare;

  /// SCANFIT option: what sizes are rounded to
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get keywordRound;

  /// SCANFIT option: puts the material on the other side of the scanned faces
  ///
  /// In en, this message translates to:
  /// **'Otherside'**
  String get keywordOtherside;

  /// SCANFIT prompt when there is one scan. A size of 0 means not rounded.
  ///
  /// In en, this message translates to:
  /// **'Press Enter to fit a sheet metal part to the scan, with sizes rounded to {size}'**
  String promptScanFit(String size);

  /// SCANFIT prompt when there are several scans. A size of 0 means not rounded.
  ///
  /// In en, this message translates to:
  /// **'Click the scan to fit a sheet metal part to, with sizes rounded to {size}'**
  String promptScanFitPick(String size);

  /// SCANFIT prompt
  ///
  /// In en, this message translates to:
  /// **'Type what to round sizes to, or 0 to keep them as measured'**
  String get promptScanFitRound;

  /// SCANFIT prompt
  ///
  /// In en, this message translates to:
  /// **'Type how thick the sheet is, or press Enter to measure it'**
  String get promptScanFitThickness;

  /// SCANFIT prompt while it works
  ///
  /// In en, this message translates to:
  /// **'Finding flat sides, bends and holes…'**
  String get promptScanFitting;

  /// SCANCOMPARE prompt while it works
  ///
  /// In en, this message translates to:
  /// **'Measuring from the scan to the parts…'**
  String get promptScanComparing;

  /// Command line note after SCANFIT: what part it made. The measured thickness is before rounding.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal {thickness} thick (measured {measured}), {bends, plural, =0{no bends} =1{1 bend} other{{bends} bends}}, {holes, plural, =0{no holes} =1{1 hole} other{{holes} holes}}'**
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  );

  /// Command line note after SCANFIT when the thickness was typed
  ///
  /// In en, this message translates to:
  /// **'Sheet metal {thickness} thick, {bends, plural, =0{no bends} =1{1 bend} other{{bends} bends}}, {holes, plural, =0{no holes} =1{1 hole} other{{holes} holes}}'**
  String noteScanFittedGiven(String thickness, int bends, int holes);

  /// How far a 3D scan is from the parts. Points far from any part don't count.
  ///
  /// In en, this message translates to:
  /// **'Half of the scan is within {half} of the part, 95% within {most}'**
  String noteScanDiffers(String half, String most);

  /// Warning after a part was fitted to a 3D scan or compared with one, and beside the colours that show the difference
  ///
  /// In en, this message translates to:
  /// **'Not proven on real scans yet. Check sizes on the real part before you make anything.'**
  String get noteScanUnproven;

  /// Command line note after SCANFIT. Otherside is an option of it and is translated as keywordOtherside.
  ///
  /// In en, this message translates to:
  /// **'The scan doesn\'t show which side the material is on. If it is wrong, undo and use Otherside.'**
  String get noteScanSideUnknown;

  /// Command line note: the SCANFIT option Otherside was turned on
  ///
  /// In en, this message translates to:
  /// **'Material goes on the other side of the scan'**
  String get noteScanOtherSideOn;

  /// Command line note: the SCANFIT option Otherside was turned off
  ///
  /// In en, this message translates to:
  /// **'Material goes on the likely side of the scan'**
  String get noteScanOtherSideOff;

  /// Command line note after SCANFIT
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flat piece was} other{{count} flat pieces were}} left out, as no bend was found to join'**
  String noteScanLeftOut(int count);

  /// Command line note after SCANFIT
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 gap in the scan was} other{{count} gaps in the scan were}} filled. Check that none is a hole.'**
  String noteScanGaps(int count);

  /// Command line note after SCANFIT
  ///
  /// In en, this message translates to:
  /// **'The edges of the sheet are hardly in the scan, so its outline is less certain'**
  String get noteScanFewEdges;

  /// Command line note: SCANFIT then asks for the thickness
  ///
  /// In en, this message translates to:
  /// **'Only one side of the sheet is in the scan, so its thickness can\'t be measured'**
  String get noteScanOneSide;

  /// Command line note after SCANFIT
  ///
  /// In en, this message translates to:
  /// **'No flat sheet found in the scan'**
  String get noteScanNoSheet;

  /// Command line note after SCANFIT
  ///
  /// In en, this message translates to:
  /// **'No sheet metal part fits the scan'**
  String get noteScanNoFit;

  /// Command line note after SCANCOMPARE
  ///
  /// In en, this message translates to:
  /// **'No part is near the scan'**
  String get noteScanNoPart;

  /// Legend, before a distance: the scan is this far inside of the part
  ///
  /// In en, this message translates to:
  /// **'Inside'**
  String get scanLegendInside;

  /// Legend, after a distance: the scan is this far outside of the part
  ///
  /// In en, this message translates to:
  /// **'Outside'**
  String get scanLegendOutside;

  /// Legend: what the gray points of a scan are
  ///
  /// In en, this message translates to:
  /// **'Gray isn\'t near a part'**
  String get scanLegendFar;

  /// Command name (VIEWEDIT): change a 2D view of 3D parts.
  ///
  /// In en, this message translates to:
  /// **'Edit view'**
  String get commandViewEdit;

  /// Command list: what VIEWEDIT does.
  ///
  /// In en, this message translates to:
  /// **'Change the lines and the scale of 2D views'**
  String get helpViewEdit;

  /// Command prompt (VIEWEDIT): the views to change.
  ///
  /// In en, this message translates to:
  /// **'Select 2D views'**
  String get promptSelectViews;

  /// Command prompt (VIEWEDIT): the options are Hidden lines, Tangent lines, Center lines and Scale.
  ///
  /// In en, this message translates to:
  /// **'Choose what to change, or press Enter to finish'**
  String get promptEditView;

  /// Command note (VIEWEDIT): what was selected holds no 2D view.
  ///
  /// In en, this message translates to:
  /// **'There is no 2D view of 3D parts among these'**
  String get noteNoViews;

  /// Command note (VIEWBASE, VIEWEDIT): lines through the middle of round holes and sides.
  ///
  /// In en, this message translates to:
  /// **'Center lines will show'**
  String get noteCenterLinesOn;

  /// Command note (VIEWBASE, VIEWEDIT).
  ///
  /// In en, this message translates to:
  /// **'Center lines won\'t show'**
  String get noteCenterLinesOff;

  /// Command option (VIEWBASE, VIEWEDIT): show or leave out the lines through the middle of round holes and sides.
  ///
  /// In en, this message translates to:
  /// **'Center lines'**
  String get keywordCenterLines;

  /// Name of the VPORTS command, which puts four viewports on a layout: the front, top and side of the model, and all of it from a corner.
  ///
  /// In en, this message translates to:
  /// **'Four views'**
  String get commandFourViews;

  /// Help text of the VPORTS command.
  ///
  /// In en, this message translates to:
  /// **'Front, top, side and corner views of the model on a layout'**
  String get helpVports;

  /// Prompt of the VPORTS command for the area to fill with four viewports. The name of the projection says how they are arranged.
  ///
  /// In en, this message translates to:
  /// **'First corner for the four views ({projection})'**
  String promptFourViews(String projection);

  /// Command history when VPORTS makes no viewports.
  ///
  /// In en, this message translates to:
  /// **'There is nothing in the model to show, or no room for the views.'**
  String get noteNothingToShow;

  /// Name of the VPALIGN command.
  ///
  /// In en, this message translates to:
  /// **'Align viewports'**
  String get commandAlignViewport;

  /// Help text of the VPALIGN command.
  ///
  /// In en, this message translates to:
  /// **'Line up what a viewport shows with another'**
  String get helpVpalign;

  /// Prompt of the VPALIGN command: the viewport that stays as it is.
  ///
  /// In en, this message translates to:
  /// **'Viewport to line up with'**
  String get promptAlignViewportTo;

  /// Prompt of the VPALIGN command: the viewport whose view is moved.
  ///
  /// In en, this message translates to:
  /// **'Viewport to move into line'**
  String get promptAlignViewport;

  /// Command history when VPALIGN is used on viewports such as one from the front and one from a corner.
  ///
  /// In en, this message translates to:
  /// **'These two views have no direction in common to line up.'**
  String get noteViewportsNotInLine;

  /// Layer menu: selects every object on the layer.
  ///
  /// In en, this message translates to:
  /// **'Select its objects'**
  String get selectLayerObjects;

  /// Layer menu: zooms the drawing to show what is on the layer.
  ///
  /// In en, this message translates to:
  /// **'Zoom to layer'**
  String get zoomToLayer;

  /// Command history when objects of a layer are asked for and none can be shown or selected: it is empty, hidden or locked.
  ///
  /// In en, this message translates to:
  /// **'Nothing on layer {layer} to show or select here.'**
  String noteNothingOnLayer(String layer);

  /// Tool that makes the layer of a clicked object the current one (AutoCAD: LAYMCUR).
  ///
  /// In en, this message translates to:
  /// **'Make layer current'**
  String get commandLayerCurrent;

  /// Tool that puts the picked objects on the current layer (AutoCAD: LAYCUR); also its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Move to current layer'**
  String get commandToCurrentLayer;

  /// Tool that thaws every layer (AutoCAD: LAYTHW).
  ///
  /// In en, this message translates to:
  /// **'Thaw all layers'**
  String get commandThawLayers;

  /// Tool that turns every layer on (AutoCAD: LAYON).
  ///
  /// In en, this message translates to:
  /// **'Turn on all layers'**
  String get commandTurnOnLayers;

  /// Prompt of LAYMCUR and LAYULK: click any object on the layer meant.
  ///
  /// In en, this message translates to:
  /// **'Select an object on the layer'**
  String get promptLayerObject;

  /// Command line note: which layer is the current one now.
  ///
  /// In en, this message translates to:
  /// **'Current layer: {name}'**
  String noteCurrentLayer(String name);

  /// Said by LAYFRZ when the current layer was among those picked.
  ///
  /// In en, this message translates to:
  /// **'The current layer can\'t be frozen'**
  String get noteCurrentLayerNotFrozen;

  /// Name of the VPLAYER command, which changes layers in one viewport only.
  ///
  /// In en, this message translates to:
  /// **'Viewport layers'**
  String get commandViewportLayers;

  /// Help text of the VPLAYER command.
  ///
  /// In en, this message translates to:
  /// **'Hide or recolor layers in one viewport only'**
  String get helpVplayer;

  /// Prompt of VPLAYER for the layers to change in the viewport.
  ///
  /// In en, this message translates to:
  /// **'Click an object on the layer, or type layer names'**
  String get promptViewportLayers;

  /// Prompt of VPLAYER for what to do with the layers named, in the viewport chosen.
  ///
  /// In en, this message translates to:
  /// **'{layers} in this viewport'**
  String promptViewportLayer(String layers);

  /// Prompt for a color, typed as a number or as three numbers with commas.
  ///
  /// In en, this message translates to:
  /// **'Color number (1 to 255) or red,green,blue'**
  String get promptLayerColor;

  /// Shown when a layer name that was typed is not in the drawing.
  ///
  /// In en, this message translates to:
  /// **'No layer is called {name}'**
  String noteNoSuchLayer(String name);

  /// Shown when what was typed for a color can not be read as one.
  ///
  /// In en, this message translates to:
  /// **'{name} is not a color'**
  String noteNoSuchColor(String name);

  /// Option of VPLAYER: show the layer in the viewport as everywhere else.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get keywordReset;

  /// Above the buttons of the layer list that change a layer in one viewport only; the name of the viewport.
  ///
  /// In en, this message translates to:
  /// **'Only in {viewport}'**
  String onlyInViewport(String viewport);

  /// Menu for the color a layer has in one viewport only.
  ///
  /// In en, this message translates to:
  /// **'Color in this viewport'**
  String get colorInViewport;

  /// Choice of color: the viewport shows the layer in its own color.
  ///
  /// In en, this message translates to:
  /// **'Same as the layer'**
  String get colorAsLayer;

  /// Block menu, title of the dialog it opens and Undo label: gives a block another name.
  ///
  /// In en, this message translates to:
  /// **'Rename block'**
  String get undoRenameBlock;

  /// Block menu and Undo label: deletes the definition of a block that is used nowhere.
  ///
  /// In en, this message translates to:
  /// **'Delete block'**
  String get undoDeleteBlock;

  /// Block menu: selects every placed copy of the block in the space shown.
  ///
  /// In en, this message translates to:
  /// **'Select its copies'**
  String get selectBlockCopies;

  /// Block menu: zooms the drawing to show the placed copies of the block.
  ///
  /// In en, this message translates to:
  /// **'Zoom to its copies'**
  String get zoomToBlockCopies;

  /// Command history when the copies of a block are asked for and none can be shown or selected in the space shown.
  ///
  /// In en, this message translates to:
  /// **'Block \"{name}\" has no copy here to show or select.'**
  String noteBlockNotHere(String name);

  /// Command name (VIEWDETAIL): a part of a 2D view drawn again at a larger scale.
  ///
  /// In en, this message translates to:
  /// **'Detail view'**
  String get commandViewDetail;

  /// Command list: what VIEWDETAIL does.
  ///
  /// In en, this message translates to:
  /// **'Draw a part of a 2D view at a larger scale'**
  String get helpViewDetail;

  /// Command prompt (VIEWDETAIL): the middle of the circle on the view.
  ///
  /// In en, this message translates to:
  /// **'Specify center of the detail'**
  String get promptDetailCenter;

  /// Command prompt (VIEWDETAIL).
  ///
  /// In en, this message translates to:
  /// **'Specify radius of the detail'**
  String get promptDetailRadius;

  /// Command prompt (VIEWDETAIL): where the larger view goes.
  ///
  /// In en, this message translates to:
  /// **'Specify position of the detail view'**
  String get promptDetailPosition;

  /// Command name (VIEWBREAK): leave out the middle of a 2D view of something long.
  ///
  /// In en, this message translates to:
  /// **'Break view'**
  String get commandViewBreak;

  /// Command list: what VIEWBREAK does.
  ///
  /// In en, this message translates to:
  /// **'Leave out the middle of a long 2D view'**
  String get helpViewBreak;

  /// Command prompt (VIEWBREAK): what is between the start and the end is left out of the view.
  ///
  /// In en, this message translates to:
  /// **'Specify where the break starts'**
  String get promptBreakStart;

  /// Command prompt (VIEWBREAK).
  ///
  /// In en, this message translates to:
  /// **'Specify where the break ends'**
  String get promptBreakEnd;

  /// Command note (VIEWBREAK).
  ///
  /// In en, this message translates to:
  /// **'The break is too short to leave anything out'**
  String get noteBreakTooShort;

  /// Command option (VIEWBREAK): show again what was left out of the view.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get keywordRestoreView;

  /// Command name (VIEWUPDATE): draw 2D views of 3D parts again.
  ///
  /// In en, this message translates to:
  /// **'Update views'**
  String get commandViewUpdate;

  /// Command list: what VIEWUPDATE does.
  ///
  /// In en, this message translates to:
  /// **'Draw 2D views again after parts were changed'**
  String get helpViewUpdate;

  /// Command prompt (VIEWUPDATE).
  ///
  /// In en, this message translates to:
  /// **'Select 2D views, or press Enter for all of them'**
  String get promptUpdateViews;

  /// Command note (VIEWUPDATE).
  ///
  /// In en, this message translates to:
  /// **'The views are up to date'**
  String get noteViewsUpdated;

  /// Command note (VIEWUPDATE).
  ///
  /// In en, this message translates to:
  /// **'Views of parts that are gone were left as they were. The others are up to date.'**
  String get noteViewsKept;

  /// Name of the SMRULED command, and heading of the settings of what it makes: a sheet metal part bent between two outlines at different heights, such as a duct from square to round. Also called a transition or a lofted bend.
  ///
  /// In en, this message translates to:
  /// **'Ruled shell'**
  String get commandRuledShell;

  /// Command list: what SMRULED does.
  ///
  /// In en, this message translates to:
  /// **'Bend a sheet between two outlines, as for a duct'**
  String get helpRuledShell;

  /// Command option (SMRULED): the outlines are the inner side of the sheet.
  ///
  /// In en, this message translates to:
  /// **'Inside'**
  String get keywordInside;

  /// Command option (SMRULED): the outlines are the outer side of the sheet.
  ///
  /// In en, this message translates to:
  /// **'Outside'**
  String get keywordOutside;

  /// Command prompt (SMRULED).
  ///
  /// In en, this message translates to:
  /// **'Select the lower outline, closed or open'**
  String get promptRuledLower;

  /// Command prompt (SMRULED).
  ///
  /// In en, this message translates to:
  /// **'Select the upper outline'**
  String get promptRuledUpper;

  /// Command prompt (SMRULED). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify height of the upper outline above the lower one <{distance}>'**
  String promptRuledHeight(String distance);

  /// Command prompt (SMRULED, Thickness option). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify sheet thickness <{distance}>'**
  String promptRuledThickness(String distance);

  /// Command prompt (SMRULED, Radius option). The value in <> is what Enter accepts.
  ///
  /// In en, this message translates to:
  /// **'Specify inside bend radius <{distance}>'**
  String promptRuledRadius(String distance);

  /// Note when what is picked for SMRULED is no outline it can use.
  ///
  /// In en, this message translates to:
  /// **'Pick a circle, an arc or a polyline without free curves.'**
  String get noteRuledOutline;

  /// Note when one outline for SMRULED is closed and the other is not.
  ///
  /// In en, this message translates to:
  /// **'Both outlines have to be closed, or both open.'**
  String get noteRuledMixed;

  /// Name of the XATTACH command, which shows another drawing file in this one as an external reference. Also its button, and the name of the undo step.
  ///
  /// In en, this message translates to:
  /// **'Attach drawing'**
  String get commandXattach;

  /// Name of the -XREF command, which reloads, detaches or binds external references by typing. Also the name of the undo step when a reference gets another file.
  ///
  /// In en, this message translates to:
  /// **'External reference'**
  String get commandXref;

  /// Command list: what -XREF does.
  ///
  /// In en, this message translates to:
  /// **'Reload, detach or bind an external reference'**
  String get helpXref;

  /// Command prompt (XATTACH): click where the reference called name goes.
  ///
  /// In en, this message translates to:
  /// **'Specify where {name} goes'**
  String promptXrefPlace(String name);

  /// Command prompt (-XREF).
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the reference'**
  String get promptXrefName;

  /// Command prompt (-XREF), before the options Reload, Detach and Bind.
  ///
  /// In en, this message translates to:
  /// **'What to do with {name}?'**
  String promptXrefAction(String name);

  /// Note, and text of the empty panel, when a drawing has no external references.
  ///
  /// In en, this message translates to:
  /// **'This drawing shows no other files.'**
  String get noteNoXrefs;

  /// Note when an external reference cannot be bound because its file was not read.
  ///
  /// In en, this message translates to:
  /// **'The file of {name} has not been read.'**
  String noteXrefNotRead(String name);

  /// Command option and menu item: read the file of an external reference again.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get keywordReload;

  /// Command option and menu item: take an external reference out of the drawing.
  ///
  /// In en, this message translates to:
  /// **'Detach'**
  String get keywordDetach;

  /// Command option: make an external reference a normal block of the drawing.
  ///
  /// In en, this message translates to:
  /// **'Bind'**
  String get keywordBind;

  /// Note when more than one sheet metal part was picked to join solids to.
  ///
  /// In en, this message translates to:
  /// **'Solids are joined to one sheet metal part at a time. The other parts were left out.'**
  String get noteSheetJoinAlone;

  /// Name of the PRESSPULL command, which pulls a face of a solid out or pushes it in.
  ///
  /// In en, this message translates to:
  /// **'Push and pull'**
  String get commandPull;

  /// Command list: what PRESSPULL does.
  ///
  /// In en, this message translates to:
  /// **'Pull a flat face of a solid out, or push it in'**
  String get helpPull;

  /// Command prompt (PRESSPULL).
  ///
  /// In en, this message translates to:
  /// **'Select a flat face of a solid'**
  String get promptPullFace;

  /// Command prompt (PRESSPULL). A number below zero pushes the face into the solid.
  ///
  /// In en, this message translates to:
  /// **'Specify how far to pull the face out, below zero to push it in'**
  String get promptPullDistance;

  /// Note (PRESSPULL) when what was clicked is round, or no solid.
  ///
  /// In en, this message translates to:
  /// **'Only the flat faces of solids can be pulled.'**
  String get notePullFlat;

  /// Note (PRESSPULL) when a sheet metal part was clicked.
  ///
  /// In en, this message translates to:
  /// **'Faces of sheet metal parts can\'t be pulled. Change the lengths of their flanges instead.'**
  String get notePullSheet;

  /// Note (PRESSPULL) when the part clicked belongs to an external reference.
  ///
  /// In en, this message translates to:
  /// **'That part belongs to another file. Change it there.'**
  String get notePullLinked;

  /// Note (PRESSPULL) when no solid is at the point that was typed.
  ///
  /// In en, this message translates to:
  /// **'There is no solid at that point.'**
  String get notePullNone;

  /// Name of the 3DCLIP command, which cuts the 3D view open with a plane to look inside. Also the title of a small bar.
  ///
  /// In en, this message translates to:
  /// **'Cut open'**
  String get commandCutView;

  /// Command list: what 3DCLIP does.
  ///
  /// In en, this message translates to:
  /// **'Cut the 3D view open with a plane, to look inside'**
  String get helpCutView;

  /// Command prompt (3DCLIP).
  ///
  /// In en, this message translates to:
  /// **'Click a face to cut along, or the inside of a hole to cut through its middle'**
  String get promptCutFace;

  /// Command prompt (3DCLIP): where the plane goes, by a click or a number.
  ///
  /// In en, this message translates to:
  /// **'Click or type where to cut'**
  String get promptCutAt;

  /// Note (3DCLIP) when there is nothing in the 3D view.
  ///
  /// In en, this message translates to:
  /// **'There is nothing in 3D to cut open.'**
  String get noteCutNothing;

  /// Option: take away the other side instead. Also a button.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get keywordFlip;

  /// Name of the SHELL command, which hollows out a solid. Also the name of that step in its history.
  ///
  /// In en, this message translates to:
  /// **'Hollow out'**
  String get commandShell;

  /// Command list: what SHELL does.
  ///
  /// In en, this message translates to:
  /// **'Hollow a solid out, with some of its faces left open'**
  String get helpShell;

  /// Command prompt (SHELL).
  ///
  /// In en, this message translates to:
  /// **'Click the faces of a solid to leave open'**
  String get promptShellFaces;

  /// Command prompt (SHELL), after a first face was clicked. The thickness is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Click more faces to leave open, or type how thick the walls are, below zero for walls outside <{thickness}>'**
  String promptShellWall(String thickness);

  /// Note (SHELL) when a face of another solid is clicked.
  ///
  /// In en, this message translates to:
  /// **'All of the faces have to be on one solid.'**
  String get noteShellOther;

  /// Note (SHELL) when a sheet metal part is clicked.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal parts can\'t be hollowed out.'**
  String get noteShellSheet;

  /// Option (SHELL): leave no face open, so that the hollow is closed all round.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get keywordClosed;

  /// Name of the MATERIAL command, which says what parts are made of. Also the heading and a row in the properties panel, and the label in Undo.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get commandMaterial;

  /// Command list: what MATERIAL does.
  ///
  /// In en, this message translates to:
  /// **'Say what parts are made of, for their looks and weight'**
  String get helpMaterial;

  /// Command prompt (MATERIAL).
  ///
  /// In en, this message translates to:
  /// **'Select parts'**
  String get promptMaterialParts;

  /// Command prompt (MATERIAL). The material is what the parts are made of so far.
  ///
  /// In en, this message translates to:
  /// **'Choose a material, now {material}'**
  String promptMaterialNow(String material);

  /// Command prompt (MATERIAL).
  ///
  /// In en, this message translates to:
  /// **'Choose a material'**
  String get promptMaterial;

  /// Command prompt (MATERIAL), for one that is not in the list.
  ///
  /// In en, this message translates to:
  /// **'Type the name of the material'**
  String get promptMaterialName;

  /// Command prompt (MATERIAL). The density is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Type its density in g/cm³ <{density}>'**
  String promptMaterialDensity(String density);

  /// Command prompt (MATERIAL), for how the surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Choose how the surface shines'**
  String get promptMaterialFinish;

  /// Note (MATERIAL) when nothing selected is a part.
  ///
  /// In en, this message translates to:
  /// **'None of these is a part that can have a material.'**
  String get noteMaterialNone;

  /// Note (MATERIAL) when the density typed is not above zero.
  ///
  /// In en, this message translates to:
  /// **'A density has to be above zero.'**
  String get noteMaterialDensity;

  /// Note (MATERIAL): what the parts weigh together.
  ///
  /// In en, this message translates to:
  /// **'Weight: {mass} kg'**
  String noteMaterialMass(String mass);

  /// Option (MATERIAL): a material that is not in the list. Also a button.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get keywordOther;

  /// Option (MATERIAL): no material. Also a button.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get keywordNone;

  /// Option (MATERIAL) and row in the properties panel: how the surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get keywordFinish;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Steel'**
  String get materialSteel;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Stainless steel'**
  String get materialStainless;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Galvanized steel'**
  String get materialGalvanized;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Painted steel'**
  String get materialPainted;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Aluminum'**
  String get materialAluminum;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Brass'**
  String get materialBrass;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get materialCopper;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Plastic'**
  String get materialPlastic;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Rubber'**
  String get materialRubber;

  /// A material of parts, as drawings and lists of parts have it.
  ///
  /// In en, this message translates to:
  /// **'Wood'**
  String get materialWood;

  /// How a surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get finishPlain;

  /// How a surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Matte'**
  String get finishMatte;

  /// How a surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Glossy'**
  String get finishGlossy;

  /// How a surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Brushed'**
  String get finishBrushed;

  /// How a surface throws light back.
  ///
  /// In en, this message translates to:
  /// **'Polished'**
  String get finishPolished;

  /// Name of the LIGHT command: where the light in the 3D view comes from.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get commandLight;

  /// Command list: what LIGHT does.
  ///
  /// In en, this message translates to:
  /// **'Choose where the light in the 3D view comes from'**
  String get helpLight;

  /// Command prompt (LIGHT). The light follows the pointer.
  ///
  /// In en, this message translates to:
  /// **'Click where the light comes from'**
  String get promptLight;

  /// Command prompt (LIGHT). The angle is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Type how far it comes from the right, in degrees, below zero for the left <{angle}>'**
  String promptLightSide(String angle);

  /// Command prompt (LIGHT), for a light that stays with the model: an angle in the plan, from the X axis. The angle is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Type its direction in the plan, in degrees from X <{angle}>'**
  String promptLightPlan(String angle);

  /// Command prompt (LIGHT). The angle is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Type how far it comes from above, in degrees <{angle}>'**
  String promptLightUp(String angle);

  /// Command prompt (LIGHT). The number is what Enter takes.
  ///
  /// In en, this message translates to:
  /// **'Type how bright it is, in percent <{percent}>'**
  String promptLightBrightness(String percent);

  /// Note (LIGHT) without a 3D view.
  ///
  /// In en, this message translates to:
  /// **'Turn the drawing in 3D first.'**
  String get noteLightNoView;

  /// Note (LIGHT) when the number is too small or too large.
  ///
  /// In en, this message translates to:
  /// **'The brightness has to be from 20 to 300 percent.'**
  String get noteLightBrightness;

  /// Option (LIGHT): how bright the light is. Also a button.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get keywordBrightness;

  /// Option (LIGHT): the light moves with the viewer. Also a button.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get keywordViewer;

  /// Option (LIGHT): the light stays with the model when that is turned. Also a button.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get keywordModel;
}

class _DartCadViewerLocalizationsDelegate
    extends LocalizationsDelegate<DartCadViewerLocalizations> {
  const _DartCadViewerLocalizationsDelegate();

  @override
  Future<DartCadViewerLocalizations> load(Locale locale) {
    return SynchronousFuture<DartCadViewerLocalizations>(
      lookupDartCadViewerLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'id',
    'it',
    'ja',
    'ko',
    'nl',
    'pl',
    'pt',
    'ru',
    'th',
    'tr',
    'uk',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_DartCadViewerLocalizationsDelegate old) => false;
}

DartCadViewerLocalizations lookupDartCadViewerLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return DartCadViewerLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'AU':
            return DartCadViewerLocalizationsEnAu();
          case 'GB':
            return DartCadViewerLocalizationsEnGb();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return DartCadViewerLocalizationsAr();
    case 'de':
      return DartCadViewerLocalizationsDe();
    case 'en':
      return DartCadViewerLocalizationsEn();
    case 'es':
      return DartCadViewerLocalizationsEs();
    case 'fr':
      return DartCadViewerLocalizationsFr();
    case 'hi':
      return DartCadViewerLocalizationsHi();
    case 'id':
      return DartCadViewerLocalizationsId();
    case 'it':
      return DartCadViewerLocalizationsIt();
    case 'ja':
      return DartCadViewerLocalizationsJa();
    case 'ko':
      return DartCadViewerLocalizationsKo();
    case 'nl':
      return DartCadViewerLocalizationsNl();
    case 'pl':
      return DartCadViewerLocalizationsPl();
    case 'pt':
      return DartCadViewerLocalizationsPt();
    case 'ru':
      return DartCadViewerLocalizationsRu();
    case 'th':
      return DartCadViewerLocalizationsTh();
    case 'tr':
      return DartCadViewerLocalizationsTr();
    case 'uk':
      return DartCadViewerLocalizationsUk();
    case 'vi':
      return DartCadViewerLocalizationsVi();
    case 'zh':
      return DartCadViewerLocalizationsZh();
  }

  throw FlutterError(
    'DartCadViewerLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
