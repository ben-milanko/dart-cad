// coverage:ignore-file
// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_id.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_th.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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

  /// App name in the window title and app bar. Product name: keep as is unless your script needs it transliterated.
  ///
  /// In en, this message translates to:
  /// **'DartCAD'**
  String get appTitle;

  /// Start screen subtitle.
  ///
  /// In en, this message translates to:
  /// **'View and edit DWG, DXF and DGN drawings'**
  String get appTagline;

  /// Start screen button.
  ///
  /// In en, this message translates to:
  /// **'Open drawing'**
  String get openDrawing;

  /// Start screen button and File menu item; also the subtitle of an unsaved new drawing.
  ///
  /// In en, this message translates to:
  /// **'New drawing'**
  String get newDrawing;

  /// Button on the start screen, and a tool: opens the 3D model that comes with the app
  ///
  /// In en, this message translates to:
  /// **'Sample model'**
  String get sampleModel;

  /// Start screen hint on desktop; shortcut is the open shortcut (⌘O or Ctrl+O).
  ///
  /// In en, this message translates to:
  /// **'or drop a file here · {shortcut}'**
  String dropHint(String shortcut);

  /// Start screen hint on phones: the formats the app reads. Keep the format names.
  ///
  /// In en, this message translates to:
  /// **'DWG R13–2018, DXF, DGN V7 and V8, STEP, IGES, SAT, PDF'**
  String get supportedFormats;

  /// Heading of the recent files list.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentFiles;

  /// Button: clears the recent files list.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearRecent;

  /// Tooltip: removes one recent file.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get removeFromList;

  /// Dialog button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Dialog button: accept the typed value.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// Dialog button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Title of the unsaved changes dialog.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// Body of the unsaved changes dialog; name is the file name.
  ///
  /// In en, this message translates to:
  /// **'{name} has changes that haven\'t been saved.'**
  String discardBody(String name);

  /// Button: drop unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// Title of the warning shown before Save replaces a file that holds more than the app can write; name is the file name.
  ///
  /// In en, this message translates to:
  /// **'Overwrite {name}?'**
  String overwriteTitle(String name);

  /// In the overwrite warning: what the file will no longer have. items is a list of DXF type names with counts, such as MULTILEADER ×3.
  ///
  /// In en, this message translates to:
  /// **'Will be removed from the file: {items}'**
  String overwriteOmitted(String items);

  /// In the overwrite warning: what stays in the file as plainer objects. items is a list of DXF type names with counts, such as DIMENSION ×4.
  ///
  /// In en, this message translates to:
  /// **'Will be saved in a simpler form: {items}'**
  String overwriteSimplified(String items);

  /// In the overwrite warning, when the file is damaged.
  ///
  /// In en, this message translates to:
  /// **'Parts of this file could not be read and will be lost.'**
  String get overwriteUnreadable;

  /// In the overwrite warning and in a snack bar after saving: edits the DGN file will not have. items is a list of type names with counts, such as LAYOUT ×1.
  ///
  /// In en, this message translates to:
  /// **'Changes that can\'t be saved as DGN: {items}'**
  String dgnUnsaved(String items);

  /// In the overwrite warning, the first time a DGN is written over.
  ///
  /// In en, this message translates to:
  /// **'Saving as DGN is new. Check the saved file in MicroStation before you rely on it.'**
  String get dgnCheckFile;

  /// Button in the overwrite warning: save under another name, leaving the original alone.
  ///
  /// In en, this message translates to:
  /// **'Save a copy…'**
  String get saveCopy;

  /// Button in the overwrite warning: replace the file anyway.
  ///
  /// In en, this message translates to:
  /// **'Overwrite'**
  String get overwrite;

  /// Name of a new drawing before it is saved; also used for the suggested file name.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// Fallback name of the open drawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get drawing;

  /// File type label in the save dialog.
  ///
  /// In en, this message translates to:
  /// **'DXF drawing'**
  String get dxfFileType;

  /// File type label in the save dialog.
  ///
  /// In en, this message translates to:
  /// **'DGN drawing'**
  String get dgnFileType;

  /// File type label in the open dialog.
  ///
  /// In en, this message translates to:
  /// **'Drawings'**
  String get drawingsFileType;

  /// Error banner; error is a system message.
  ///
  /// In en, this message translates to:
  /// **'Could not save {name}: {error}'**
  String couldNotSave(String name, String error);

  /// Snack bar after saving.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String saved(String name);

  /// Error banner.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker: {error}'**
  String couldNotOpenPicker(String error);

  /// Error banner when a recent file is gone.
  ///
  /// In en, this message translates to:
  /// **'Could not read {name}. It may have been moved or deleted.'**
  String couldNotReadMoved(String name);

  /// Error banner after opening a damaged drawing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Parts of this drawing could not be read (1 error). See drawing info.} other{Parts of this drawing could not be read ({count} errors). See drawing info.}}'**
  String partsUnreadable(int count);

  /// Error banner when a file cannot be opened; message is the reason.
  ///
  /// In en, this message translates to:
  /// **'{name}: {message}'**
  String openFailed(String name, String message);

  /// Reason a file cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'Not a DWG, DXF, DGN, STEP, IGES, SAT or PDF file'**
  String get notADrawing;

  /// Error banner; error is a system message.
  ///
  /// In en, this message translates to:
  /// **'Could not read {name}: {error}'**
  String couldNotRead(String name, String error);

  /// Shown while a drawing loads.
  ///
  /// In en, this message translates to:
  /// **'Opening {name}…'**
  String opening(String name);

  /// Shown while a file is dragged over the window.
  ///
  /// In en, this message translates to:
  /// **'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it'**
  String get dropToOpen;

  /// Button on the error banner: opens drawing info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// Tooltip: closes the error banner.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// Context menu item; command is the English command name.
  ///
  /// In en, this message translates to:
  /// **'Repeat {command}'**
  String repeatCommand(String command);

  /// Tooltip and context menu item.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Tooltip and context menu item; label names the change (e.g. Line).
  ///
  /// In en, this message translates to:
  /// **'Undo {label}'**
  String undoNamed(String label);

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// Tooltip; label names the change.
  ///
  /// In en, this message translates to:
  /// **'Redo {label}'**
  String redoNamed(String label);

  /// Context menu item.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// Context menu item.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// Undo label: objects pasted from the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get undoPaste;

  /// Side panel tab (AutoCAD Properties palette).
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get propertiesTab;

  /// Side panel tab and tooltip of the layers button on phones.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get layersTab;

  /// Toolbar tooltip; the key is in brackets.
  ///
  /// In en, this message translates to:
  /// **'Zoom out (−)'**
  String get zoomOut;

  /// Toolbar tooltip; the key is in brackets.
  ///
  /// In en, this message translates to:
  /// **'Zoom in (+)'**
  String get zoomIn;

  /// Toolbar tooltip; Home is the key.
  ///
  /// In en, this message translates to:
  /// **'Zoom extents (Home)'**
  String get zoomExtentsHome;

  /// Toolbar tooltip (phones).
  ///
  /// In en, this message translates to:
  /// **'Zoom extents'**
  String get zoomExtents;

  /// Ribbon button and menu item: zooms to show the selected objects.
  ///
  /// In en, this message translates to:
  /// **'Zoom to selection'**
  String get zoomSelection;

  /// Toolbar tooltip: shows or hides the side panel.
  ///
  /// In en, this message translates to:
  /// **'Properties and layers'**
  String get propertiesAndLayers;

  /// Tooltip of the File menu button.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get fileMenu;

  /// File menu item.
  ///
  /// In en, this message translates to:
  /// **'Open…'**
  String get openFile;

  /// File menu item.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// File menu item.
  ///
  /// In en, this message translates to:
  /// **'Save as DXF…'**
  String get saveAsDxf;

  /// File menu item, for a drawing opened from a DGN.
  ///
  /// In en, this message translates to:
  /// **'Save as DGN…'**
  String get saveAsDgn;

  /// File menu item: picks font files (.shx, .ttf, .otf) to draw text with.
  ///
  /// In en, this message translates to:
  /// **'Add fonts…'**
  String get addShxFonts;

  /// Brief message after adding font files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 font added} other{{count} fonts added}}'**
  String shxFontsAdded(int count);

  /// Brief message when none of the files picked can be used.
  ///
  /// In en, this message translates to:
  /// **'None of those files is a font'**
  String get noShxFonts;

  /// File menu submenu: the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Language menu item: follow the device language.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// Tool tooltip: select objects.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get toolSelect;

  /// Tool tooltip: pan the view.
  ///
  /// In en, this message translates to:
  /// **'Pan'**
  String get toolPan;

  /// Tool tooltip; Z is the command alias.
  ///
  /// In en, this message translates to:
  /// **'Zoom to box (Z)'**
  String get toolZoomWindow;

  /// Tool tooltip; DI is the command alias.
  ///
  /// In en, this message translates to:
  /// **'Measure (DI)'**
  String get toolMeasure;

  /// Display menu item.
  ///
  /// In en, this message translates to:
  /// **'Show lineweights'**
  String get showLineweights;

  /// Display menu item.
  ///
  /// In en, this message translates to:
  /// **'Dark background'**
  String get darkBackground;

  /// Tool, display menu item and dialog title: what the model and the sheets are drawn on.
  ///
  /// In en, this message translates to:
  /// **'Background colors'**
  String get backgroundColors;

  /// Below the fields of the background colors dialog. Keep the two examples as they are.
  ///
  /// In en, this message translates to:
  /// **'Pick a color, or type one such as #F5F0E1 or 245,240,225. Drawings and prints don\'t change.'**
  String get colorTypedHint;

  /// Choice of background color.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get colorBlack;

  /// Choice of background color, a yellowish white.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get colorCream;

  /// Tooltip of the display menu button.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displayMenu;

  /// Tooltip of the drawing info button.
  ///
  /// In en, this message translates to:
  /// **'Drawing info'**
  String get drawingInfo;

  /// Tooltip of the drawing info button when the reader reported problems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Drawing info (1 reader message)} other{Drawing info ({count} reader messages)}}'**
  String drawingInfoMessages(int count);

  /// Tooltip (phones): opens the draw and modify commands.
  ///
  /// In en, this message translates to:
  /// **'Draw and modify'**
  String get drawAndModify;

  /// Tool palette heading (AutoCAD Draw panel).
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get paletteDraw;

  /// Tool palette heading (AutoCAD Modify panel).
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get paletteModify;

  /// Hint while the zoom window tool is active.
  ///
  /// In en, this message translates to:
  /// **'Drag a box to zoom to it'**
  String get hintDragZoomBox;

  /// Measure hint (mouse).
  ///
  /// In en, this message translates to:
  /// **'Click the first point · snaps to vertices'**
  String get hintMeasureFirstClick;

  /// Measure hint (touch).
  ///
  /// In en, this message translates to:
  /// **'Tap the first point · snaps to vertices'**
  String get hintMeasureFirstTap;

  /// Measure hint (mouse).
  ///
  /// In en, this message translates to:
  /// **'Click the second point'**
  String get hintMeasureSecondClick;

  /// Measure hint (touch).
  ///
  /// In en, this message translates to:
  /// **'Tap the second point'**
  String get hintMeasureSecondTap;

  /// Tooltip: ends the current tool; Esc is the key.
  ///
  /// In en, this message translates to:
  /// **'Done (Esc)'**
  String get doneEsc;

  /// Status bar: visible layers out of the layers in the current space.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{visible}/1 layer} other{{visible}/{total} layers}}'**
  String statusLayers(int visible, int total);

  /// Status bar: number of selected objects.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String statusSelected(int count);

  /// Status bar toggle label (AutoCAD GRID). Short, upper case where the script has case.
  ///
  /// In en, this message translates to:
  /// **'GRID'**
  String get statusGrid;

  /// Status bar toggle label (AutoCAD SNAP).
  ///
  /// In en, this message translates to:
  /// **'SNAP'**
  String get statusSnap;

  /// Status bar toggle label (AutoCAD POLAR).
  ///
  /// In en, this message translates to:
  /// **'POLAR'**
  String get statusPolar;

  /// Status bar toggle label (AutoCAD OSNAP).
  ///
  /// In en, this message translates to:
  /// **'OSNAP'**
  String get statusOsnap;

  /// Status bar toggle label (AutoCAD ORTHO).
  ///
  /// In en, this message translates to:
  /// **'ORTHO'**
  String get statusOrtho;

  /// Status bar tooltip; F7 is the key.
  ///
  /// In en, this message translates to:
  /// **'Grid display (F7)'**
  String get statusGridTooltip;

  /// Status bar tooltip; F9 is the key.
  ///
  /// In en, this message translates to:
  /// **'Snap to grid (F9)'**
  String get statusSnapTooltip;

  /// Status bar tooltip; F10 is the key.
  ///
  /// In en, this message translates to:
  /// **'Polar tracking, {angle} (F10)'**
  String statusPolarTooltip(String angle);

  /// Status bar tooltip; F3 is the key.
  ///
  /// In en, this message translates to:
  /// **'Object snap (F3)'**
  String get statusOsnapTooltip;

  /// Status bar tooltip; F8 is the key.
  ///
  /// In en, this message translates to:
  /// **'Ortho mode (F8)'**
  String get statusOrthoTooltip;

  /// Hint of the empty command line.
  ///
  /// In en, this message translates to:
  /// **'Type a command'**
  String get typeACommand;

  /// Tooltip (phones): type a value for the running command.
  ///
  /// In en, this message translates to:
  /// **'Type a value'**
  String get typeAValue;

  /// Hint of the value field. Keep x,y and @dx,dy: they are typed coordinate syntax.
  ///
  /// In en, this message translates to:
  /// **'Value, x,y or @dx,dy'**
  String get valueHint;

  /// Tooltip (phones): the Enter key for the running command.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get enterKey;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get infoFormat;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get infoVersion;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get infoUnits;

  /// Drawing info row: number of objects in model space.
  ///
  /// In en, this message translates to:
  /// **'Model entities'**
  String get infoModelEntities;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get infoLayers;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get infoBlocks;

  /// Drawing info row.
  ///
  /// In en, this message translates to:
  /// **'Layouts'**
  String get infoLayouts;

  /// Drawing info value: no layouts.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get infoNone;

  /// Drawing info value: the drawing does not say its units.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get unitsNotSet;

  /// Drawing info value: drawing units.
  ///
  /// In en, this message translates to:
  /// **'{unit, select, inches{Inches} feet{Feet} miles{Miles} millimeters{Millimeters} centimeters{Centimeters} meters{Meters} kilometers{Kilometers} other{Unitless}}'**
  String unitName(String unit);

  /// Drawing info: the reader reported nothing.
  ///
  /// In en, this message translates to:
  /// **'Read without problems.'**
  String get readWithoutProblems;

  /// Drawing info heading.
  ///
  /// In en, this message translates to:
  /// **'Reader messages ({count})'**
  String readerMessages(int count);

  /// Drawing info: messages not listed.
  ///
  /// In en, this message translates to:
  /// **'…and {count} more'**
  String moreMessages(int count);

  /// Properties palette heading when nothing is selected.
  ///
  /// In en, this message translates to:
  /// **'No selection'**
  String get noSelection;

  /// Properties row: the layer new objects go on.
  ///
  /// In en, this message translates to:
  /// **'Current layer'**
  String get currentLayer;

  /// Properties palette help when nothing is selected.
  ///
  /// In en, this message translates to:
  /// **'Select objects to see and change their properties. Click to pick, drag left-to-right for a window or right-to-left for a crossing selection.'**
  String get selectionHelp;

  /// Properties heading for several objects of one type.
  ///
  /// In en, this message translates to:
  /// **'{type} ({count})'**
  String selectionOfType(String type, int count);

  /// Properties heading for several objects of different types.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String selectionAll(int count);

  /// Selection breakdown item: an object type and how many are selected.
  ///
  /// In en, this message translates to:
  /// **'{type} {count}'**
  String typeCount(String type, int count);

  /// Properties section (AutoCAD General).
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get sectionGeneral;

  /// Properties section (AutoCAD Geometry).
  ///
  /// In en, this message translates to:
  /// **'Geometry'**
  String get sectionGeometry;

  /// Properties section listing the attribute values of a block.
  ///
  /// In en, this message translates to:
  /// **'Attributes'**
  String get sectionAttributes;

  /// Properties row; also its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Layer'**
  String get propLayer;

  /// Properties row; also its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get propColor;

  /// Properties row; also its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Linetype'**
  String get propLinetype;

  /// Properties row; also its Undo label.
  ///
  /// In en, this message translates to:
  /// **'Lineweight'**
  String get propLineweight;

  /// Properties value when the selection differs (AutoCAD *VARIES*).
  ///
  /// In en, this message translates to:
  /// **'*VARIES*'**
  String get varies;

  /// A lineweight in millimeters.
  ///
  /// In en, this message translates to:
  /// **'{value} mm'**
  String lineweightMm(String value);

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Start X'**
  String get propStartX;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Start Y'**
  String get propStartY;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'End X'**
  String get propEndX;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'End Y'**
  String get propEndY;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get propLength;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get propAngle;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Center X'**
  String get propCenterX;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Center Y'**
  String get propCenterY;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get propRadius;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Diameter'**
  String get propDiameter;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Circumference'**
  String get propCircumference;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get propArea;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Start angle'**
  String get propStartAngle;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'End angle'**
  String get propEndAngle;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Arc length'**
  String get propArcLength;

  /// Properties row: number of vertices.
  ///
  /// In en, this message translates to:
  /// **'Vertices'**
  String get propVertices;

  /// Properties row: whether the polyline is closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get propClosed;

  /// Properties row (AutoCAD polyline global width).
  ///
  /// In en, this message translates to:
  /// **'Global width'**
  String get propGlobalWidth;

  /// Properties row: text contents.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get propContents;

  /// Properties row: text height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get propHeight;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get propRotation;

  /// Properties row.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get propPosition;

  /// Properties row: block name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get propName;

  /// Properties row: block scale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get propScale;

  /// Property row: a block's scale along its X axis.
  ///
  /// In en, this message translates to:
  /// **'Scale X'**
  String get propScaleX;

  /// Property row: a block's scale along its Y axis.
  ///
  /// In en, this message translates to:
  /// **'Scale Y'**
  String get propScaleY;

  /// Properties row: a block attribute value.
  ///
  /// In en, this message translates to:
  /// **'Attribute'**
  String get propAttribute;

  /// Property row and dialog field: the name of a block attribute.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get propTag;

  /// Property row and dialog field: the question asked for a block attribute.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get propPrompt;

  /// Property row and dialog field: the value a block attribute has unless another is given.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get propDefault;

  /// Property row with a switch: the block attribute is kept as data but not drawn.
  ///
  /// In en, this message translates to:
  /// **'Invisible'**
  String get propInvisible;

  /// Property row with a switch: the block attribute has the same value in every reference of the block.
  ///
  /// In en, this message translates to:
  /// **'Constant'**
  String get propConstant;

  /// Properties row: X coordinate of a point object. Usually kept as X.
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get propPointX;

  /// Properties row: Y coordinate of a point object. Usually kept as Y.
  ///
  /// In en, this message translates to:
  /// **'Y'**
  String get propPointY;

  /// Properties row: lower-left corner of the object.
  ///
  /// In en, this message translates to:
  /// **'Extents min'**
  String get propExtentsMin;

  /// Properties row: upper-right corner of the object.
  ///
  /// In en, this message translates to:
  /// **'Extents max'**
  String get propExtentsMax;

  /// Dialog title and Undo label for editing text.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get editText;

  /// Title of the dialog that edits a block's attribute values, followed by a colon and the block's name; also the Undo label.
  ///
  /// In en, this message translates to:
  /// **'Edit attributes'**
  String get editAttributes;

  /// Title of the dialog that edits the tag, prompt and default of a block attribute; also the Undo label.
  ///
  /// In en, this message translates to:
  /// **'Edit attribute definition'**
  String get editDefinition;

  /// Shown over the drawing while a block is being edited, before a button that closes it.
  ///
  /// In en, this message translates to:
  /// **'Editing block {name}. Changes show everywhere it is placed.'**
  String hintEditingBlock(String name);

  /// Button that ends editing a block and goes back to the drawing.
  ///
  /// In en, this message translates to:
  /// **'Close block'**
  String get closeBlock;

  /// Message when the ATTEDIT command runs and no block with attributes is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a block that has attributes first.'**
  String get attributesNeedBlock;

  /// Message when the DDEDIT command runs and no text is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a text first.'**
  String get editNeedsText;

  /// Context menu item that moves the selection to the clipboard, and the Undo label for it.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// Toolbar button and page title: the sheet metal designer.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal'**
  String get sheetMetal;

  /// Message when Sheet metal is started without a usable selection.
  ///
  /// In en, this message translates to:
  /// **'Select a closed outline first. Closed shapes inside it become holes.'**
  String get sheetNeedsOutline;

  /// Sheet metal page: heading over the part's thickness and bend radius.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get sheetPart;

  /// Sheet metal page: sheet thickness.
  ///
  /// In en, this message translates to:
  /// **'Thickness'**
  String get sheetThickness;

  /// Sheet metal page: default inside bend radius.
  ///
  /// In en, this message translates to:
  /// **'Bend radius'**
  String get sheetBendRadius;

  /// Sheet metal page: position of the neutral line in a bend, 0 to 1.
  ///
  /// In en, this message translates to:
  /// **'K-factor'**
  String get sheetKFactor;

  /// Sheet metal page: button that adds a flange to the selected edge.
  ///
  /// In en, this message translates to:
  /// **'Add flange'**
  String get sheetAddFlange;

  /// Sheet metal page: a flange in the list.
  ///
  /// In en, this message translates to:
  /// **'Flange {number}'**
  String sheetFlange(int number);

  /// Sheet metal page: whether a flange bends up or down.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get sheetDirection;

  /// Sheet metal page: bend direction.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get sheetUp;

  /// Sheet metal page: bend direction.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get sheetDown;

  /// Sheet metal page: flange position; the bend starts at the edge.
  ///
  /// In en, this message translates to:
  /// **'Bend outside'**
  String get sheetBendOutside;

  /// Sheet metal page: flange position; its inside face lines up with the edge.
  ///
  /// In en, this message translates to:
  /// **'Material outside'**
  String get sheetMaterialOutside;

  /// Sheet metal page: flange position; its outside face lines up with the edge.
  ///
  /// In en, this message translates to:
  /// **'Material inside'**
  String get sheetMaterialInside;

  /// Sheet metal page: distance from the start of the edge to the flange.
  ///
  /// In en, this message translates to:
  /// **'Start inset'**
  String get sheetStartInset;

  /// Sheet metal page: distance from the flange to the end of the edge.
  ///
  /// In en, this message translates to:
  /// **'End inset'**
  String get sheetEndInset;

  /// Sheet metal page: the cut beside a bend.
  ///
  /// In en, this message translates to:
  /// **'Bend relief'**
  String get sheetRelief;

  /// Sheet metal page: no bend relief.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get sheetReliefNone;

  /// Sheet metal page: bend relief shape.
  ///
  /// In en, this message translates to:
  /// **'Rectangular'**
  String get sheetReliefRectangular;

  /// Sheet metal page: bend relief shape with a rounded end.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get sheetReliefRound;

  /// Sheet metal page: switch that shows one bend flat.
  ///
  /// In en, this message translates to:
  /// **'Unbend'**
  String get sheetUnbend;

  /// Sheet metal page: left end of the folding slider.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get sheetFlat;

  /// Sheet metal page: right end of the folding slider.
  ///
  /// In en, this message translates to:
  /// **'Folded'**
  String get sheetFolded;

  /// Sheet metal page: heading over the unfolded sheet's size.
  ///
  /// In en, this message translates to:
  /// **'Flat pattern'**
  String get sheetFlatPattern;

  /// Sheet metal page: width and height of the flat pattern.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get sheetFlatSize;

  /// Sheet metal page: heading over the table of bends.
  ///
  /// In en, this message translates to:
  /// **'Bend table'**
  String get sheetBendTable;

  /// Bend table column: flat length a bend uses (bend allowance).
  ///
  /// In en, this message translates to:
  /// **'Allowance'**
  String get sheetAllowance;

  /// Bend table column: bend deduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get sheetDeduction;

  /// Sheet metal page: warning.
  ///
  /// In en, this message translates to:
  /// **'Flanges overlap in the flat pattern.'**
  String get sheetProblemOverlap;

  /// Sheet metal page: warning.
  ///
  /// In en, this message translates to:
  /// **'A hole reaches past the edge.'**
  String get sheetProblemHoleOutside;

  /// Sheet metal page: warning.
  ///
  /// In en, this message translates to:
  /// **'A hole is close enough to a bend to distort.'**
  String get sheetProblemHoleNearBend;

  /// Sheet metal page: message when a solid from another program was opened as a part. Its corner cuts through the sheet were made square to it.
  ///
  /// In en, this message translates to:
  /// **'The walls of this part meet at a slant through the sheet. Here they are cut square, as wide as their inner side.'**
  String get sheetSquared;

  /// Sheet metal page: a change was refused. The reason is in English.
  ///
  /// In en, this message translates to:
  /// **'That can\'t be made: {reason}'**
  String sheetCantMake(String reason);

  /// Sheet metal page: button for an angled view.
  ///
  /// In en, this message translates to:
  /// **'3D'**
  String get sheetView3d;

  /// Sheet metal page: button for the view from above.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get sheetViewTop;

  /// Sheet metal page: button for the view from the front.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get sheetViewFront;

  /// Sheet metal page: button for the view from the right-hand side.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get sheetViewRight;

  /// Sheet metal page menu.
  ///
  /// In en, this message translates to:
  /// **'Open part…'**
  String get sheetOpenPart;

  /// Sheet metal page menu, and Undo label in the drawing.
  ///
  /// In en, this message translates to:
  /// **'Place flat pattern in drawing'**
  String get sheetPlaceFlat;

  /// Sheet metal page menu.
  ///
  /// In en, this message translates to:
  /// **'Export folded part (STL)…'**
  String get sheetExportStl;

  /// File type name in open and save dialogs.
  ///
  /// In en, this message translates to:
  /// **'Sheet metal parts'**
  String get sheetPartFileType;

  /// File menu item.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF…'**
  String get exportPdf;

  /// File menu item.
  ///
  /// In en, this message translates to:
  /// **'Print…'**
  String get print;

  /// Title of the dialog that asks what goes in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get exportPdfTitle;

  /// Title of the dialog that asks what to print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printTitle;

  /// Button that makes the PDF.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportButton;

  /// Button that opens the print preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get printPreview;

  /// Heading above the list of model space and layouts to export or print.
  ///
  /// In en, this message translates to:
  /// **'Sheets'**
  String get pdfSheets;

  /// Label of the paper size list.
  ///
  /// In en, this message translates to:
  /// **'Paper size'**
  String get pdfPaper;

  /// First choice in the paper size list: each layout's own paper and scale.
  ///
  /// In en, this message translates to:
  /// **'From the drawing'**
  String get pdfPaperFromDrawing;

  /// Note under the paper size when one is chosen.
  ///
  /// In en, this message translates to:
  /// **'The drawing is scaled to fit the paper.'**
  String get pdfPaperFit;

  /// Label of the list of ways to color an export.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get pdfColors;

  /// Choice in the colors list: keep the drawing's colors.
  ///
  /// In en, this message translates to:
  /// **'As drawn'**
  String get pdfColorsDrawn;

  /// Choice in the colors list.
  ///
  /// In en, this message translates to:
  /// **'Grayscale'**
  String get pdfColorsGray;

  /// Choice in the colors list: every line black.
  ///
  /// In en, this message translates to:
  /// **'All black'**
  String get pdfColorsBlack;

  /// File type label in the save dialog.
  ///
  /// In en, this message translates to:
  /// **'PDF document'**
  String get pdfFileType;

  /// Progress message while a PDF is made for exporting or printing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the PDF…'**
  String get preparingPdf;

  /// Message after making a PDF. characters is a list of single characters.
  ///
  /// In en, this message translates to:
  /// **'These characters could not be included and show as ?: {characters}'**
  String pdfMissingCharacters(String characters);

  /// Message after making a PDF. files is a list of file names.
  ///
  /// In en, this message translates to:
  /// **'Images left out: {files}'**
  String pdfMissingImages(String files);

  /// Error banner; error is a system message.
  ///
  /// In en, this message translates to:
  /// **'Could not print: {error}'**
  String couldNotPrint(String error);

  /// List entry: the flat piece the flanges grow from.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get sheetBase;

  /// Button: folds the sheet back over itself along the picked edge.
  ///
  /// In en, this message translates to:
  /// **'Add hem'**
  String get sheetAddHem;

  /// Number field: angle in degrees that narrows a flange at the start of its edge.
  ///
  /// In en, this message translates to:
  /// **'Start miter'**
  String get sheetStartMiter;

  /// Number field: angle in degrees that narrows a flange at the end of its edge.
  ///
  /// In en, this message translates to:
  /// **'End miter'**
  String get sheetEndMiter;

  /// Number field: width of the bend relief cut.
  ///
  /// In en, this message translates to:
  /// **'Relief width'**
  String get sheetReliefWidth;

  /// Number field: how far the bend relief cut goes past the bend.
  ///
  /// In en, this message translates to:
  /// **'Relief depth'**
  String get sheetReliefDepth;

  /// Choice: where a flange's length is measured from.
  ///
  /// In en, this message translates to:
  /// **'Length from'**
  String get sheetMeasure;

  /// Length measured from the outside faces, as an outside dimension on a drawing.
  ///
  /// In en, this message translates to:
  /// **'Outside faces'**
  String get sheetMeasureOutside;

  /// Length measured from the end of the bend, the flat part only.
  ///
  /// In en, this message translates to:
  /// **'End of bend'**
  String get sheetMeasureTangent;

  /// Length measured from where the inside faces of the plate and the flange would meet.
  ///
  /// In en, this message translates to:
  /// **'Inside faces'**
  String get sheetMeasureInside;

  /// Number field: how much further out, or in when negative, the bend is than its position puts it.
  ///
  /// In en, this message translates to:
  /// **'Offset'**
  String get sheetBendOffset;

  /// Row in the tree of parts that opens to the less common settings of a flange: where its length is measured from, its position, insets, corners and relief.
  ///
  /// In en, this message translates to:
  /// **'Edge options'**
  String get sheetEdgeOptions;

  /// Choice: which face the bend radius of a flange is that of.
  ///
  /// In en, this message translates to:
  /// **'Radius type'**
  String get sheetRadiusType;

  /// Bend radius of the inside face.
  ///
  /// In en, this message translates to:
  /// **'Inside'**
  String get sheetRadiusInside;

  /// Bend radius of the outside face.
  ///
  /// In en, this message translates to:
  /// **'Outside'**
  String get sheetRadiusOutside;

  /// Choice: which angle the angle of a flange is.
  ///
  /// In en, this message translates to:
  /// **'Angle type'**
  String get sheetAngleType;

  /// How far the sheet turns at the bend.
  ///
  /// In en, this message translates to:
  /// **'Bend'**
  String get sheetAngleBend;

  /// The angle between the plate and the flange: 180 degrees less the bend angle.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get sheetAngleIncluded;

  /// Flange position: the outside of the bend is tangent to a plane square to the plate at the edge, so that the bend is all inside the edge.
  ///
  /// In en, this message translates to:
  /// **'Tangent'**
  String get sheetBendTangent;

  /// Number field: how much wider than its bend the flange is at its start.
  ///
  /// In en, this message translates to:
  /// **'Start extension'**
  String get sheetStartExtension;

  /// Number field: how much wider than its bend the flange is at its end.
  ///
  /// In en, this message translates to:
  /// **'End extension'**
  String get sheetEndExtension;

  /// Choice under Unfold by: the bend uses the rule of the whole part and has none of its own.
  ///
  /// In en, this message translates to:
  /// **'As the part'**
  String get sheetAsPart;

  /// Sheet metal tool and button: the selected flange also bends the edges clicked next, with the same sizes.
  ///
  /// In en, this message translates to:
  /// **'Bend another edge'**
  String get sheetAddEdge;

  /// List entry: a hole in a sheet metal piece.
  ///
  /// In en, this message translates to:
  /// **'Hole {number}'**
  String sheetHole(int number);

  /// Button: adds a round hole.
  ///
  /// In en, this message translates to:
  /// **'Round hole'**
  String get sheetRoundHole;

  /// Button: adds a rectangular hole.
  ///
  /// In en, this message translates to:
  /// **'Rectangular hole'**
  String get sheetRectangularHole;

  /// Number field: width of a rectangular hole.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get sheetWidth;

  /// Choice: how the flange meets its neighbor at the start of its edge.
  ///
  /// In en, this message translates to:
  /// **'Start corner'**
  String get sheetStartCorner;

  /// Choice: how the flange meets its neighbor at the end of its edge.
  ///
  /// In en, this message translates to:
  /// **'End corner'**
  String get sheetEndCorner;

  /// Corner between two flanges left open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get sheetCornerOpen;

  /// Corner where the inside faces of two flanges meet.
  ///
  /// In en, this message translates to:
  /// **'Edges meet'**
  String get sheetCornerMeet;

  /// Corner where this flange covers the end of its neighbor.
  ///
  /// In en, this message translates to:
  /// **'Covers the other'**
  String get sheetCornerCovers;

  /// Corner where the neighbor covers the end of this flange.
  ///
  /// In en, this message translates to:
  /// **'Covered by the other'**
  String get sheetCornerCovered;

  /// Number field: space left between two flanges at a corner.
  ///
  /// In en, this message translates to:
  /// **'Gap'**
  String get sheetGap;

  /// Button: closes every open corner between two flanges.
  ///
  /// In en, this message translates to:
  /// **'Close corners'**
  String get sheetCloseCorners;

  /// Properties palette: width of a viewport.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get propWidth;

  /// Properties palette: switch that keeps zooming and panning in a viewport from changing what it shows.
  ///
  /// In en, this message translates to:
  /// **'View locked'**
  String get propViewLocked;

  /// Properties palette: switch for whether a viewport shows the model.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get propViewOn;

  /// Properties palette: names of the layers a viewport hides.
  ///
  /// In en, this message translates to:
  /// **'Frozen layers'**
  String get propFrozenLayers;

  /// Status bar: how many objects are hidden.
  ///
  /// In en, this message translates to:
  /// **'{count} hidden'**
  String statusHidden(int count);

  /// Page title, heading and file type name: 3D solids.
  ///
  /// In en, this message translates to:
  /// **'Solids'**
  String get solids;

  /// Heading over the buttons that add a solid.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get solidAdd;

  /// A box-shaped solid.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get solidBox;

  /// A wedge-shaped solid.
  ///
  /// In en, this message translates to:
  /// **'Wedge'**
  String get solidWedge;

  /// A cylinder.
  ///
  /// In en, this message translates to:
  /// **'Cylinder'**
  String get solidCylinder;

  /// A cone, or a cone cut off flat.
  ///
  /// In en, this message translates to:
  /// **'Cone'**
  String get solidCone;

  /// A sphere.
  ///
  /// In en, this message translates to:
  /// **'Sphere'**
  String get solidSphere;

  /// A ring-shaped solid.
  ///
  /// In en, this message translates to:
  /// **'Torus'**
  String get solidTorus;

  /// A solid made by moving an outline up.
  ///
  /// In en, this message translates to:
  /// **'Extrusion'**
  String get solidExtrusion;

  /// A solid made by turning an outline about a line.
  ///
  /// In en, this message translates to:
  /// **'Revolution'**
  String get solidRevolution;

  /// Button: extrudes the outline selected in the drawing.
  ///
  /// In en, this message translates to:
  /// **'Extrude outline'**
  String get solidExtrude;

  /// Button: revolves the outline selected in the drawing.
  ///
  /// In en, this message translates to:
  /// **'Revolve outline'**
  String get solidRevolve;

  /// Hint shown when no outline was selected.
  ///
  /// In en, this message translates to:
  /// **'To extrude or revolve, select closed outlines in the drawing first. A single line selected with them is the axis to revolve about.'**
  String get solidOutlineHint;

  /// Number field: radius of a cone at its top.
  ///
  /// In en, this message translates to:
  /// **'Top radius'**
  String get solidTopRadius;

  /// Number field: radius of a torus's tube.
  ///
  /// In en, this message translates to:
  /// **'Tube radius'**
  String get solidTubeRadius;

  /// Label of a solid's volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get solidVolume;

  /// Tooltip of the button that removes the solid.
  ///
  /// In en, this message translates to:
  /// **'Delete solid'**
  String get solidDelete;

  /// Menu item: opens a saved file of solids.
  ///
  /// In en, this message translates to:
  /// **'Open solids…'**
  String get solidOpen;

  /// Menu item: exports the solids as a STEP file.
  ///
  /// In en, this message translates to:
  /// **'Export STEP…'**
  String get solidExportStep;

  /// Menu item: exports the solids as an STL file.
  ///
  /// In en, this message translates to:
  /// **'Export STL…'**
  String get solidExportStl;

  /// Message when Extrude or Revolve is started without a usable selection.
  ///
  /// In en, this message translates to:
  /// **'Select a closed outline first.'**
  String get solidNeedsOutline;

  /// Status bar toggle for object snap tracking; short, like OSNAP.
  ///
  /// In en, this message translates to:
  /// **'TRACK'**
  String get statusTrack;

  /// Tooltip of the object snap tracking toggle.
  ///
  /// In en, this message translates to:
  /// **'Object snap tracking (F11)'**
  String get statusTrackTooltip;

  /// Tooltip of a status bar toggle that has a menu. {mode} is what it toggles.
  ///
  /// In en, this message translates to:
  /// **'{mode}. Right-click for settings'**
  String statusMenuTooltip(String mode);

  /// Status bar: tooltip of the button that stops working in a viewport and goes back to the layout round it.
  ///
  /// In en, this message translates to:
  /// **'Back to the sheet'**
  String get viewportLeave;

  /// Title of the window that edits text styles (font, height, width), and its button on the ribbon.
  ///
  /// In en, this message translates to:
  /// **'Text styles'**
  String get textStyles;

  /// Properties row and window: the text style of a text or of new text.
  ///
  /// In en, this message translates to:
  /// **'Text style'**
  String get textStyle;

  /// Tooltip of the button beside the text style, and the Undo label of changing styles.
  ///
  /// In en, this message translates to:
  /// **'Edit text styles'**
  String get textStyleEdit;

  /// Properties row: the font a text is drawn in.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get propFont;

  /// In the list of fonts: text whose style names no font.
  ///
  /// In en, this message translates to:
  /// **'Default font'**
  String get fontDefault;

  /// First choice in the list of fonts in a browser. The browser then asks whether the page may see the installed fonts.
  ///
  /// In en, this message translates to:
  /// **'Use this computer’s fonts…'**
  String get fontsOfComputer;

  /// Tick box: the bold version of a font.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get fontBold;

  /// Tick box: the italic version of a font.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get fontItalic;

  /// Text style: a height that all its text gets. With 0 the height is asked for each text.
  ///
  /// In en, this message translates to:
  /// **'Fixed height (0: ask)'**
  String get textFixedHeight;

  /// Text style: how wide its letters are drawn, 1 being the usual width.
  ///
  /// In en, this message translates to:
  /// **'Width factor'**
  String get textWidthFactor;

  /// Text style: angle in degrees that its letters lean to the right.
  ///
  /// In en, this message translates to:
  /// **'Slant (°)'**
  String get textSlant;

  /// Title of the dialog that edits dimension styles (how dimensions look).
  ///
  /// In en, this message translates to:
  /// **'Dimension styles'**
  String get dimStyles;

  /// Label of the choice of dimension style, in the dialog and the Properties palette.
  ///
  /// In en, this message translates to:
  /// **'Dimension style'**
  String get dimStyle;

  /// Choice of dimension style when none has been set: sizes follow the current text height.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get dimStyleAuto;

  /// Button that makes a new dimension style from the current one, and the title of the prompt for its name.
  ///
  /// In en, this message translates to:
  /// **'New style'**
  String get dimStyleNew;

  /// Message when a new dimension style has the name of another.
  ///
  /// In en, this message translates to:
  /// **'There is already a style with that name.'**
  String get dimStyleTaken;

  /// Tooltip of the button that opens the dimension style dialog, and Undo label for its changes.
  ///
  /// In en, this message translates to:
  /// **'Edit dimension styles'**
  String get dimStyleEdit;

  /// Dimension style setting.
  ///
  /// In en, this message translates to:
  /// **'Text height'**
  String get dimTextHeight;

  /// Dimension style setting.
  ///
  /// In en, this message translates to:
  /// **'Arrow size'**
  String get dimArrowSize;

  /// Dimension style setting: how many decimals measurements show.
  ///
  /// In en, this message translates to:
  /// **'Decimals'**
  String get dimDecimals;

  /// Dimension style switch: write 2.50 instead of 2.5.
  ///
  /// In en, this message translates to:
  /// **'Show trailing zeros'**
  String get dimTrailingZeros;

  /// Dimension style setting: multiplies the size of text, arrows and gaps.
  ///
  /// In en, this message translates to:
  /// **'Overall scale'**
  String get dimScale;

  /// Dimension style setting: measurements are multiplied by it.
  ///
  /// In en, this message translates to:
  /// **'Measurement factor'**
  String get dimFactor;

  /// Dimension style setting: text in front of measurements.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get dimPrefix;

  /// Dimension style setting: text after measurements, such as mm.
  ///
  /// In en, this message translates to:
  /// **'Suffix'**
  String get dimSuffix;

  /// Dimension style setting.
  ///
  /// In en, this message translates to:
  /// **'Arrowheads'**
  String get dimArrowheads;

  /// Choice of arrowhead: a filled arrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get dimArrow;

  /// Choice of arrowhead: a short slanted line, as architects use.
  ///
  /// In en, this message translates to:
  /// **'Tick'**
  String get dimTick;

  /// Dimension style setting.
  ///
  /// In en, this message translates to:
  /// **'Text position'**
  String get dimTextPlace;

  /// Choice of text position on a dimension line.
  ///
  /// In en, this message translates to:
  /// **'Above the line'**
  String get dimTextAbove;

  /// Choice of text position: in a gap in the dimension line.
  ///
  /// In en, this message translates to:
  /// **'In the line'**
  String get dimTextInLine;

  /// Choice of text position on a dimension line.
  ///
  /// In en, this message translates to:
  /// **'Below the line'**
  String get dimTextBelow;

  /// Dimension style setting.
  ///
  /// In en, this message translates to:
  /// **'Text direction'**
  String get dimTextTurn;

  /// Choice of text direction: turned with the dimension line.
  ///
  /// In en, this message translates to:
  /// **'Along the line'**
  String get dimTextAlong;

  /// Choice of text direction: always horizontal.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get dimTextLevel;

  /// Dimension style setting: between the measured point and the extension line.
  ///
  /// In en, this message translates to:
  /// **'Gap from object'**
  String get dimLineGap;

  /// Dimension style setting: how far extension lines go beyond the dimension line.
  ///
  /// In en, this message translates to:
  /// **'Extension past line'**
  String get dimLinePast;

  /// Button: steps the sheet up along the picked edge, to a level parallel to the rest.
  ///
  /// In en, this message translates to:
  /// **'Add jog'**
  String get sheetAddJog;

  /// List entry: a jog, a step in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Jog {number}'**
  String sheetJog(int number);

  /// Choice for a jog's position: the folded part stays as large as before.
  ///
  /// In en, this message translates to:
  /// **'Keeps size'**
  String get sheetJogKeeps;

  /// Choice for a jog's position: the jog makes the part larger.
  ///
  /// In en, this message translates to:
  /// **'Adds size'**
  String get sheetJogAdds;

  /// Button: presses a round dish into the sheet.
  ///
  /// In en, this message translates to:
  /// **'Round stamp'**
  String get sheetRoundStamp;

  /// Button: presses a rectangular dish into the sheet.
  ///
  /// In en, this message translates to:
  /// **'Rectangular stamp'**
  String get sheetRectangularStamp;

  /// Button: presses a ventilation slot, cut along one side, into the sheet.
  ///
  /// In en, this message translates to:
  /// **'Louvre'**
  String get sheetAddLouvre;

  /// List entry: a dish pressed into the sheet.
  ///
  /// In en, this message translates to:
  /// **'Stamp {number}'**
  String sheetStamp(int number);

  /// List entry: a ventilation slot in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Louvre {number}'**
  String sheetLouvre(int number);

  /// Number field: how far a stamp, louvre or bead goes out of the sheet.
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get sheetDepth;

  /// Number field: rounding of the corners of a stamp's outline.
  ///
  /// In en, this message translates to:
  /// **'Corner radius'**
  String get sheetCornerRadius;

  /// Switch: the stamp has walls but no bottom.
  ///
  /// In en, this message translates to:
  /// **'Open bottom'**
  String get sheetOpenBottom;

  /// Button: turns the selected hole into a pressed dish of the same outline.
  ///
  /// In en, this message translates to:
  /// **'Make it a stamp'**
  String get sheetMakeStamp;

  /// Tooltip of the button that removes a stamp, louvre or bead.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sheetDeleteForm;

  /// Warning under the flat pattern.
  ///
  /// In en, this message translates to:
  /// **'A stamp, louvre or bead is too close to an edge, a bend, a hole or another one.'**
  String get sheetProblemFormNoRoom;

  /// Page setup of a layout: the paper stands upright.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get paperPortrait;

  /// Page setup of a layout: the paper lies on its side.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get paperLandscape;

  /// Two or more solids joined; names the result and the button.
  ///
  /// In en, this message translates to:
  /// **'Union'**
  String get solidUnion;

  /// One solid with others cut out of it; names the result and the button.
  ///
  /// In en, this message translates to:
  /// **'Subtraction'**
  String get solidSubtraction;

  /// What solids have in common; names the result and the button.
  ///
  /// In en, this message translates to:
  /// **'Intersection'**
  String get solidIntersection;

  /// Hint after Union or Intersection is chosen.
  ///
  /// In en, this message translates to:
  /// **'Click the solid to combine it with.'**
  String get solidPickOther;

  /// Hint after Subtraction is chosen: the picked solid is removed from the first.
  ///
  /// In en, this message translates to:
  /// **'Click the solid to cut away.'**
  String get solidPickTool;

  /// Button: takes a combined solid apart into the original ones.
  ///
  /// In en, this message translates to:
  /// **'Separate'**
  String get solidSeparate;

  /// Hint beside the Fillet and Chamfer buttons, which stay off until an edge is picked in the 3D view.
  ///
  /// In en, this message translates to:
  /// **'Click edges in the view first.'**
  String get solidPickEdges;

  /// Button: removes a fillet or chamfer, so that the solid has its original edges.
  ///
  /// In en, this message translates to:
  /// **'Restore edges'**
  String get solidRestoreEdges;

  /// 3D menu: shows the drawing in 3D in place of the plan.
  ///
  /// In en, this message translates to:
  /// **'3D view'**
  String get view3d;

  /// Button over the 3D view, and 3D menu: shows the flat drawing again.
  ///
  /// In en, this message translates to:
  /// **'Back to plan'**
  String get backToPlan;

  /// Button over the 3D view that opens a list of directions to look from.
  ///
  /// In en, this message translates to:
  /// **'View from'**
  String get viewFrom;

  /// 3D view directions: from the south-west corner above, all three sides alike.
  ///
  /// In en, this message translates to:
  /// **'Southwest isometric'**
  String get viewSouthwest;

  /// 3D view directions: from the south-east corner above.
  ///
  /// In en, this message translates to:
  /// **'Southeast isometric'**
  String get viewSoutheast;

  /// 3D view directions: from the north-east corner above.
  ///
  /// In en, this message translates to:
  /// **'Northeast isometric'**
  String get viewNortheast;

  /// 3D view directions: from the north-west corner above.
  ///
  /// In en, this message translates to:
  /// **'Northwest isometric'**
  String get viewNorthwest;

  /// 3D view directions: from below.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get viewBottom;

  /// 3D view directions: from behind.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get viewBack;

  /// 3D view directions: from the left-hand side.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get viewLeft;

  /// 3D view style: all edges, see-through.
  ///
  /// In en, this message translates to:
  /// **'Wireframe'**
  String get styleWireframe;

  /// 3D view style: only the edges that nothing covers.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get styleHidden;

  /// 3D view style: coloured faces without edges.
  ///
  /// In en, this message translates to:
  /// **'Shaded'**
  String get styleShaded;

  /// 3D view style: coloured faces with their edges.
  ///
  /// In en, this message translates to:
  /// **'Shaded with edges'**
  String get styleShadedWithEdges;

  /// File menu item, and tooltip of a button on the page that shows a PDF: turns a PDF's pages into objects of a drawing.
  ///
  /// In en, this message translates to:
  /// **'Import PDF…'**
  String get importPdf;

  /// Button on the page that shows a PDF: turns its pages into objects of a drawing.
  ///
  /// In en, this message translates to:
  /// **'Import as drawing…'**
  String get importPdfAsDrawing;

  /// Title of the dialog that asks what to import from a PDF, and name of that change for Undo.
  ///
  /// In en, this message translates to:
  /// **'Import PDF'**
  String get importPdfTitle;

  /// Button that imports from the PDF.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importButton;

  /// Label of the choice of pages to import from a PDF.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get importPdfPages;

  /// Choice of pages: only the one being looked at. page is its number.
  ///
  /// In en, this message translates to:
  /// **'This page ({page})'**
  String importPdfThisPage(int page);

  /// Choice of pages to import. count is at least 2.
  ///
  /// In en, this message translates to:
  /// **'All {count} pages'**
  String importPdfAllPages(int count);

  /// Label of the field for a PDF page's scale, a number after 1:.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get importPdfScale;

  /// Help under the scale field.
  ///
  /// In en, this message translates to:
  /// **'The scale printed on the sheet, so that lengths come out at their real size.'**
  String get importPdfScaleHelp;

  /// Help under the scale field while it has the scale the PDF itself gives.
  ///
  /// In en, this message translates to:
  /// **'Found in the PDF.'**
  String get importPdfScaleFound;

  /// Label of the choice between a new drawing and the open one.
  ///
  /// In en, this message translates to:
  /// **'Import into'**
  String get importPdfInto;

  /// Heading over what to import from a PDF: text, filled areas, pictures.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get importPdfInclude;

  /// What to import from a PDF: its text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get importPdfText;

  /// What to import from a PDF: its filled areas.
  ///
  /// In en, this message translates to:
  /// **'Filled areas'**
  String get importPdfFills;

  /// What to import from a PDF: its pictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get importPdfPictures;

  /// Message after importing from a PDF. name is its file name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 object imported from {name}} other{{count} objects imported from {name}}}'**
  String importPdfDone(int count, String name);

  /// Added to the message after importing when the PDF had nothing but pictures.
  ///
  /// In en, this message translates to:
  /// **'This is a scan or a picture, so its lines can\'t be edited one by one.'**
  String get importPdfOnlyPictures;

  /// Added to the message after importing. items is a list of kinds of content with how many of each, in English.
  ///
  /// In en, this message translates to:
  /// **'Left out: {items}'**
  String importPdfLeftOut(String items);

  /// Message when a PDF's pages were empty. name is its file name.
  ///
  /// In en, this message translates to:
  /// **'Nothing to import was found in {name}'**
  String importPdfNothing(String name);

  /// Error message. name is a PDF's file name.
  ///
  /// In en, this message translates to:
  /// **'{name} is protected with a password, so it can\'t be opened'**
  String pdfNeedsPassword(String name);

  /// Added to the message after saving a drawing, when pictures imported from a PDF couldn't be written beside it. files is a list of file names.
  ///
  /// In en, this message translates to:
  /// **'These pictures from the PDF aren\'t in the file: {files}'**
  String picturesNotSaved(String files);

  /// Title of the page where a part's flat outline is drawn
  ///
  /// In en, this message translates to:
  /// **'Sketch'**
  String get sketch;

  /// Button in the sheet metal panel that opens the sketch of the selected piece
  ///
  /// In en, this message translates to:
  /// **'Edit sketch'**
  String get sketchEdit;

  /// Button that closes the sketch and updates the part
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get sketchFinish;

  /// Message when a constraint or size is refused in a sketch
  ///
  /// In en, this message translates to:
  /// **'That can\'t hold together with the other constraints and dimensions.'**
  String get sketchConflict;

  /// Message when a constraint or dimension in a sketch would add nothing
  ///
  /// In en, this message translates to:
  /// **'The sketch already does that, so it isn\'t needed.'**
  String get sketchNeedless;

  /// Hint at the bottom of a sketch while selecting
  ///
  /// In en, this message translates to:
  /// **'Click lines and points to constrain them, or drag them. Shift adds to the selection.'**
  String get sketchHintSelect;

  /// Hint while drawing lines in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click where each line starts and ends. Esc stops.'**
  String get sketchHintLine;

  /// Hint while drawing a rectangle in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click two opposite corners.'**
  String get sketchHintRectangle;

  /// Hint while drawing a circle in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click the center, then a point on the circle.'**
  String get sketchHintCircle;

  /// Hint while drawing an arc in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click both ends of the arc, then a point on it.'**
  String get sketchHintArc;

  /// Hint while rounding corners in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click a corner between two lines to round it.'**
  String get sketchHintFillet;

  /// Hint while adding dimensions to a sketch
  ///
  /// In en, this message translates to:
  /// **'Click a line, a circle, or two things, then where the dimension goes.'**
  String get sketchHintDimension;

  /// Constraint in a sketch: two points in one place, or a point on a line or circle
  ///
  /// In en, this message translates to:
  /// **'Coincident'**
  String get sketchCoincident;

  /// Constraint in a sketch: two lines run the same way
  ///
  /// In en, this message translates to:
  /// **'Parallel'**
  String get sketchParallel;

  /// Constraint in a sketch: two lines lie on one line
  ///
  /// In en, this message translates to:
  /// **'Collinear'**
  String get sketchCollinear;

  /// Constraint in a sketch: two lines of one length or two circles of one radius
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get sketchEqual;

  /// Constraint in a sketch: two points mirrored in a line
  ///
  /// In en, this message translates to:
  /// **'Symmetric'**
  String get sketchSymmetric;

  /// Constraint in a sketch: two circles or arcs with one center
  ///
  /// In en, this message translates to:
  /// **'Concentric'**
  String get sketchConcentric;

  /// Constraint in a sketch: a point that can't move
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get sketchFixed;

  /// Switch in a sketch: the selected lines only help to place others and are not cut
  ///
  /// In en, this message translates to:
  /// **'Construction'**
  String get sketchConstruction;

  /// Heading of the constraints in a sketch
  ///
  /// In en, this message translates to:
  /// **'Constraints'**
  String get sketchConstraints;

  /// Under the constraints heading when nothing is selected in a sketch
  ///
  /// In en, this message translates to:
  /// **'Select lines, circles or points to constrain them.'**
  String get sketchPickFirst;

  /// Heading of the list of sizes in a sketch
  ///
  /// In en, this message translates to:
  /// **'Dimensions'**
  String get sketchDimensions;

  /// Status of a sketch in which nothing can move any more
  ///
  /// In en, this message translates to:
  /// **'Fully defined'**
  String get sketchDefined;

  /// Status of a sketch: how many more dimensions or constraints it takes to pin everything down
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 size or position still open} other{{count} sizes or positions still open}}'**
  String sketchFree(int count);

  /// Choice of scale when exporting a PDF or printing: whatever makes the drawing fill the paper.
  ///
  /// In en, this message translates to:
  /// **'Fit to the paper'**
  String get pdfScaleFit;

  /// Help under the scale field when exporting a PDF or printing.
  ///
  /// In en, this message translates to:
  /// **'For the model. Layouts keep their own scale.'**
  String get pdfScaleHelp;

  /// Message after exporting a PDF or before printing.
  ///
  /// In en, this message translates to:
  /// **'The drawing is bigger than the paper at this scale, so its edges are cut off.'**
  String get pdfCutOff;

  /// Label of the choice of how much of the model to export as PDF or print.
  ///
  /// In en, this message translates to:
  /// **'Part of the model'**
  String get pdfArea;

  /// Choice of how much of the model to export or print.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get pdfAreaAll;

  /// Choice of how much of the model to export or print: only the part visible on the screen now.
  ///
  /// In en, this message translates to:
  /// **'What the window shows'**
  String get pdfAreaView;

  /// Title of the dialog that makes a workshop drawing (a sheet with views, sizes and bend table) of a 3D part, and the name of that step in Undo.
  ///
  /// In en, this message translates to:
  /// **'Workshop drawing'**
  String get workshopDrawing;

  /// File menu of the sheet metal and solids pages: opens the workshop drawing dialog.
  ///
  /// In en, this message translates to:
  /// **'Make workshop drawing…'**
  String get workshopDrawingMenu;

  /// Workshop drawing dialog, and a cell of the title block: what the part is called.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get workshopTitle;

  /// Workshop drawing dialog and title block.
  ///
  /// In en, this message translates to:
  /// **'Drawing number'**
  String get workshopNumber;

  /// Workshop drawing dialog and title block: the issue of the drawing, such as A.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get workshopRevision;

  /// Workshop drawing dialog and title block: what the part is made of.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get workshopMaterial;

  /// Workshop drawing dialog and title block: surface finish, such as powder coat.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get workshopFinish;

  /// Workshop drawing dialog and title block: who made the drawing.
  ///
  /// In en, this message translates to:
  /// **'Drawn by'**
  String get workshopDrawnBy;

  /// Workshop drawing dialog and title block.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get workshopDate;

  /// Workshop drawing dialog: check box to draw edges behind the part, dashed.
  ///
  /// In en, this message translates to:
  /// **'Hidden lines'**
  String get workshopHidden;

  /// Workshop drawing dialog: check box to draw thin lines where flat sheet runs into a bend.
  ///
  /// In en, this message translates to:
  /// **'Lines where bends start'**
  String get workshopTangent;

  /// Workshop drawing dialog: check box to add a view of the part cut in half.
  ///
  /// In en, this message translates to:
  /// **'Section view'**
  String get workshopSection;

  /// Name under a section view on the drawing, shown in capitals. letters is A-A.
  ///
  /// In en, this message translates to:
  /// **'Section {letters}'**
  String workshopSectionName(String letters);

  /// Name under the isometric view on the drawing, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Isometric'**
  String get workshopIsometric;

  /// Column of the bend table on the drawing: the number of the bend, such as B1. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Bend'**
  String get workshopBend;

  /// Title block: which sheet of how many, such as 1 / 1.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get workshopSheet;

  /// Hint while trimming curves in a sketch
  ///
  /// In en, this message translates to:
  /// **'Click the piece of a line, arc or circle to cut away.'**
  String get sketchHintTrim;

  /// 3D view, on or off: what is further away looks smaller.
  ///
  /// In en, this message translates to:
  /// **'Perspective'**
  String get viewPerspective;

  /// Hint in the empty sketch a new sheet metal part starts from
  ///
  /// In en, this message translates to:
  /// **'Draw a closed outline for a plate, or the open side view of a part to fold it from.'**
  String get sketchHintNew;

  /// Heading for the open side view a sheet metal part is folded from
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get sheetProfile;

  /// Button that opens the sketch of a sheet metal part's profile
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get sheetEditProfile;

  /// Switch for which side of its drawn profile the sheet metal is on
  ///
  /// In en, this message translates to:
  /// **'Sheet on the other side of the line'**
  String get sheetProfileFlip;

  /// Shown for a flange whose sizes come from the part's profile
  ///
  /// In en, this message translates to:
  /// **'The profile sets its length and bend.'**
  String get sheetProfileDrives;

  /// Button over the 3D view, and heading of the panel it opens, for putting the 3D parts of a drawing together.
  ///
  /// In en, this message translates to:
  /// **'Assembly'**
  String get assembly;

  /// Assembly panel: what a 3D part without a name is called.
  ///
  /// In en, this message translates to:
  /// **'Part {number}'**
  String assemblyPart(int number);

  /// Assembly panel: shown in place of the tools.
  ///
  /// In en, this message translates to:
  /// **'There are no 3D parts in this drawing.'**
  String get assemblyNoParts;

  /// Assembly panel: how many 3D parts the drawing has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 part} other{{count} parts}}'**
  String assemblyParts(int count);

  /// Assembly panel: clicking in the 3D view selects parts. One of three modes; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get assemblySelect;

  /// Assembly panel: dragging in the 3D view moves parts. One of three modes; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Drag'**
  String get assemblyDrag;

  /// Assembly panel: picking places on two parts brings them together. One of three modes; keep it short.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get assemblyFit;

  /// Assembly panel: what to do in Select mode.
  ///
  /// In en, this message translates to:
  /// **'Click parts to select them. Hold Shift to add more.'**
  String get assemblySelectHint;

  /// Assembly panel: what to do in Drag mode.
  ///
  /// In en, this message translates to:
  /// **'Drag a part to slide it along the face you take it by.'**
  String get assemblyDragHint;

  /// Assembly panel: first step of Fit mode.
  ///
  /// In en, this message translates to:
  /// **'Click a face, hole or edge on the part to move.'**
  String get assemblyFitFirst;

  /// Assembly panel: second step of Fit mode.
  ///
  /// In en, this message translates to:
  /// **'Click where it goes on another part. {part} will move.'**
  String assemblyFitSecond(String part);

  /// Assembly panel: a part can't be fitted there without breaking what it was fitted to just before.
  ///
  /// In en, this message translates to:
  /// **'That can\'t be done together with the fits before it.'**
  String get assemblyRefused;

  /// Assembly panel: how far apart the last fit keeps the two places.
  ///
  /// In en, this message translates to:
  /// **'Distance between'**
  String get assemblyDistance;

  /// Assembly panel button: turns the part that was just fitted the other way round.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get assemblyFlip;

  /// Assembly panel: heading over the fields that move and turn selected parts.
  ///
  /// In en, this message translates to:
  /// **'No parts selected'**
  String get assemblyNoneSelected;

  /// Assembly panel: heading over the fields that move and turn selected parts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 part selected} other{{count} parts selected}}'**
  String assemblySelected(int count);

  /// Assembly panel button, and Undo label: moves the selected parts by the distances typed.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get assemblyMove;

  /// Assembly panel: degrees to turn the selected parts by.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get assemblyAngle;

  /// Assembly panel buttons: turn the selected parts about the X, Y or Z axis.
  ///
  /// In en, this message translates to:
  /// **'Turn about {axis}'**
  String assemblyTurn(String axis);

  /// Undo label: parts were turned.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get assemblyTurned;

  /// Assembly panel: heading over the fields for making copies of parts.
  ///
  /// In en, this message translates to:
  /// **'Copies in a row'**
  String get assemblyCopies;

  /// Assembly panel: how many copies to add.
  ///
  /// In en, this message translates to:
  /// **'Number of copies'**
  String get assemblyCount;

  /// Assembly panel: the distance from each copy to the next, in X, Y and Z.
  ///
  /// In en, this message translates to:
  /// **'Spacing'**
  String get assemblySpacing;

  /// Assembly panel button, and Undo label: adds copies of the selected parts.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get assemblyCopy;

  /// Assembly panel: heading over the clash check and the parts list.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get assemblyCheck;

  /// Assembly panel button: finds parts that overlap.
  ///
  /// In en, this message translates to:
  /// **'Check for clashes'**
  String get assemblyClashes;

  /// Assembly panel: result of the clash check.
  ///
  /// In en, this message translates to:
  /// **'No parts overlap.'**
  String get assemblyNoClash;

  /// Assembly panel: result of the clash check, over a list of the pairs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pair of parts overlaps} other{{count} pairs of parts overlap}}'**
  String assemblyClashCount(int count);

  /// Assembly panel: under the result of the clash check.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 part has gaps in its surface, so the check is not certain for it.} other{{count} parts have gaps in their surface, so the check is not certain for them.}}'**
  String assemblyUnsure(int count);

  /// Assembly panel: how far two overlapping parts reach into each other. {depth} is a length with its unit.
  ///
  /// In en, this message translates to:
  /// **'At least {depth} deep'**
  String assemblyDepth(String depth);

  /// Assembly panel button and title of the dialog it opens, with a table of the parts and how many there are of each.
  ///
  /// In en, this message translates to:
  /// **'Parts list'**
  String get assemblyPartsList;

  /// Parts list: heading of the column of numbers.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get assemblyItem;

  /// Parts list: heading of the column of part names.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get assemblyName;

  /// Parts list: heading of the column that says how many there are of a part.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get assemblyQuantity;

  /// Parts list: heading of the column with length × width × height.
  ///
  /// In en, this message translates to:
  /// **'Overall size'**
  String get assemblySize;

  /// Parts list button: puts the table on the clipboard, for pasting into a spreadsheet.
  ///
  /// In en, this message translates to:
  /// **'Copy as text'**
  String get assemblyCopyList;

  /// Sheet metal page menu and 3D menu: opens the window that makes the files for a laser cutter.
  ///
  /// In en, this message translates to:
  /// **'Make lasercut file…'**
  String get lasercutMenu;

  /// Title of the window that makes files for a laser cutter from sheet metal parts.
  ///
  /// In en, this message translates to:
  /// **'Lasercut file'**
  String get lasercutFile;

  /// Lasercut window: how many of a part to cut.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get lasercutQuantity;

  /// Lasercut window: 3D solids in the drawing that no flat sheet can be bent into.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 solid is left out: it isn\'t bent from one sheet.} other{{count} solids are left out: they aren\'t bent from one sheet.}}'**
  String lasercutLeftOut(int count);

  /// Message when the lasercut command finds no sheet metal part.
  ///
  /// In en, this message translates to:
  /// **'There is no sheet metal part to cut here. Select one, or go to the drawing that has the 3D part.'**
  String get lasercutNone;

  /// How 3D parts are shown (wireframe, shaded and so on): title of the list, label in the properties palette, and tooltip.
  ///
  /// In en, this message translates to:
  /// **'Visual style'**
  String get visualStyle;

  /// 3D view style: shaded with a metal-like shine.
  ///
  /// In en, this message translates to:
  /// **'Realistic'**
  String get styleRealistic;

  /// 3D view style: from cold to warm tones instead of dark to light.
  ///
  /// In en, this message translates to:
  /// **'Conceptual'**
  String get styleConceptual;

  /// 3D view style: shaded in one grey, whatever the colours.
  ///
  /// In en, this message translates to:
  /// **'Shades of gray'**
  String get styleShadesOfGray;

  /// 3D view style: see-through faces with every edge.
  ///
  /// In en, this message translates to:
  /// **'X-ray'**
  String get styleXRay;

  /// 3D view style: lines as if drawn by hand.
  ///
  /// In en, this message translates to:
  /// **'Sketchy'**
  String get styleSketchy;

  /// Command history: VSCURRENT on a sheet with several viewports and none chosen.
  ///
  /// In en, this message translates to:
  /// **'Select a viewport first.'**
  String get styleNeedsViewport;

  /// Right-click menu on a 3D part: opens the page to change it.
  ///
  /// In en, this message translates to:
  /// **'Edit part'**
  String get editPart;

  /// Right-click menu, under Layer: hides the layers of the selected objects.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOffLayer;

  /// Sheet metal tool: starts a new part.
  ///
  /// In en, this message translates to:
  /// **'New part'**
  String get sheetNewPart;

  /// Heading over the list of a part's features, in the order they were made.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get sheetHistory;

  /// Sheet metal tool: writes the part to a file. Also the title of the dialog that asks which kind.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get sheetExport;

  /// Hint while a sheet metal tool waits: the user has to click an edge of the part, where the flange, hem or jog goes.
  ///
  /// In en, this message translates to:
  /// **'Click an edge of the part.'**
  String get sheetClickEdge;

  /// Menu item and dialog title: gives a feature of a part another name.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get sheetRename;

  /// Menu item: shows the part as it was right after this feature was made. New features go in there.
  ///
  /// In en, this message translates to:
  /// **'Roll back to here'**
  String get sheetRollBack;

  /// Button: ends rolling back, so that all features of the part show again.
  ///
  /// In en, this message translates to:
  /// **'Show the whole part'**
  String get sheetShowWhole;

  /// Menu item: leaves a feature out of the part without deleting it (suppress, in other CAD programs).
  ///
  /// In en, this message translates to:
  /// **'Suppress'**
  String get sheetLeaveOut;

  /// Menu item: puts a feature that was left out back into the part (unsuppress).
  ///
  /// In en, this message translates to:
  /// **'Unsuppress'**
  String get sheetPutBack;

  /// Tooltip of the menu button of a feature, before a colon and the feature's name.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get sheetFeatureMenu;

  /// Note under a feature that came from another program and is only listed.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be changed here'**
  String get sheetOtherStep;

  /// Menu during a command: a submenu of object snaps, used for the next point only.
  ///
  /// In en, this message translates to:
  /// **'Snap for next point'**
  String get snapNextPoint;

  /// Command line menu: copies the lines of the command history as text.
  ///
  /// In en, this message translates to:
  /// **'Copy history'**
  String get copyHistory;

  /// Button on the solids page: sketch on the clicked flat face and add what is drawn to the solid
  ///
  /// In en, this message translates to:
  /// **'Add on face'**
  String get solidFaceAdd;

  /// Button on the solids page: sketch on the clicked flat face and cut what is drawn out of the solid
  ///
  /// In en, this message translates to:
  /// **'Cut from face'**
  String get solidFaceCut;

  /// Beside the buttons that sketch on a face of a solid, while no flat face is picked
  ///
  /// In en, this message translates to:
  /// **'Click a flat face to sketch on it.'**
  String get solidPickFace;

  /// Under a part of a solid that was sketched on a face which no longer exists
  ///
  /// In en, this message translates to:
  /// **'The face this was sketched on is gone, so it stays where it was.'**
  String get solidFaceGone;

  /// Hint in the empty sketch that a solid is made from
  ///
  /// In en, this message translates to:
  /// **'Draw one or more closed outlines.'**
  String get solidSketchHint;

  /// Tooltip of a document tab's close button, and in the menu a right-click on the tab opens.
  ///
  /// In en, this message translates to:
  /// **'Close tab'**
  String get closeTab;

  /// In the menu of a document tab: closes every tab but this one.
  ///
  /// In en, this message translates to:
  /// **'Close other tabs'**
  String get closeOtherTabs;

  /// In the menu of a document tab: closes the tabs after this one.
  ///
  /// In en, this message translates to:
  /// **'Close tabs to the right'**
  String get closeTabsToRight;

  /// In the menu of a document tab: closes every tab.
  ///
  /// In en, this message translates to:
  /// **'Close all tabs'**
  String get closeAllTabs;

  /// In the menu of a document tab: puts the tabs in order of file name.
  ///
  /// In en, this message translates to:
  /// **'Sort tabs by name'**
  String get sortTabsByName;

  /// Tooltip of the button at the end of the tabs that shows them all with pictures.
  ///
  /// In en, this message translates to:
  /// **'View all tabs'**
  String get viewAllTabs;

  /// Tooltip of the button with the number of open tabs on phones.
  ///
  /// In en, this message translates to:
  /// **'Open tabs'**
  String get openTabs;

  /// Heading of the view of all open tabs.
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get tabs;

  /// Tooltip in the view of all tabs: starts selecting several.
  ///
  /// In en, this message translates to:
  /// **'Select tabs'**
  String get selectTabs;

  /// Hint in the search field of the view of all tabs.
  ///
  /// In en, this message translates to:
  /// **'Search tabs'**
  String get searchTabs;

  /// Tooltip of the button that clears that search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearTabSearch;

  /// Shown when no tab matches the search.
  ///
  /// In en, this message translates to:
  /// **'No matching tabs'**
  String get noMatchingTabs;

  /// Tooltip in the view of all tabs: closes the selected ones.
  ///
  /// In en, this message translates to:
  /// **'Close selected'**
  String get closeSelectedTabs;

  /// Below the view of all tabs: how many are open.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String tabsOpenCount(int count);

  /// Tooltip in the view of all tabs: saves a copy of each selected document in a folder.
  ///
  /// In en, this message translates to:
  /// **'Save copies'**
  String get saveCopies;

  /// Title of the dialog about unsaved changes, on closing a document, a window or the app.
  ///
  /// In en, this message translates to:
  /// **'Save changes?'**
  String get saveChangesTitle;

  /// Button: close without saving the changes.
  ///
  /// In en, this message translates to:
  /// **'Don\'t save'**
  String get dontSave;

  /// Button: save every document with unsaved changes, then close.
  ///
  /// In en, this message translates to:
  /// **'Save all'**
  String get saveAll;

  /// Asked when closing several documents with unsaved changes at once.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A document has unsaved changes.} other{{count} documents have unsaved changes.}}'**
  String discardMany(int count);

  /// In the menu of a document tab: shows its file in Finder or the file manager.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get showInFolder;

  /// Shown when that failed.
  ///
  /// In en, this message translates to:
  /// **'Could not show the file in its folder.'**
  String get couldNotShowInFolder;

  /// Sheet metal tool: bends a flat piece across along a line, set by its distance from an edge that the user clicks.
  ///
  /// In en, this message translates to:
  /// **'Add bend'**
  String get sheetAddBend;

  /// List entry: a bend across a piece of sheet.
  ///
  /// In en, this message translates to:
  /// **'Bend {number}'**
  String sheetBend(int number);

  /// Number field: how far the bend line is from the edge it is measured from.
  ///
  /// In en, this message translates to:
  /// **'Distance from edge'**
  String get sheetFromEdge;

  /// Tooltip of the Finish button on the page of a 3D part.
  ///
  /// In en, this message translates to:
  /// **'Put the part in the drawing and go back'**
  String get partFinishTip;

  /// Menu item on the page of a 3D part: writes it to a file of its own, apart from the drawing.
  ///
  /// In en, this message translates to:
  /// **'Save to a part file…'**
  String get partSaveFile;

  /// Menu item on a panel's title: docks it to the left side of the window.
  ///
  /// In en, this message translates to:
  /// **'Dock left'**
  String get dockLeft;

  /// Menu item on a panel's title: docks it to the right side of the window.
  ///
  /// In en, this message translates to:
  /// **'Dock right'**
  String get dockRight;

  /// Menu item on a panel's title: docks it along the top, below the toolbar.
  ///
  /// In en, this message translates to:
  /// **'Dock at top'**
  String get dockTop;

  /// Menu item on a panel's title: docks it along the bottom of the window.
  ///
  /// In en, this message translates to:
  /// **'Dock at bottom'**
  String get dockBottom;

  /// Menu item on a panel's title: lifts it off the side of the window so that it floats over the drawing.
  ///
  /// In en, this message translates to:
  /// **'Float'**
  String get dockFloat;

  /// Button and menu item: shrinks a panel to its title.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get dockCollapse;

  /// Button and menu item: shows a panel again that was shrunk to its title.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get dockExpand;

  /// Menu item: puts every panel back where it was at first.
  ///
  /// In en, this message translates to:
  /// **'Reset panel layout'**
  String get dockReset;

  /// Name of the menu that lists the panels of the window (Properties, Layers, command line) to show or hide.
  ///
  /// In en, this message translates to:
  /// **'Panels'**
  String get panels;

  /// Name of the panel where commands are typed.
  ///
  /// In en, this message translates to:
  /// **'Command line'**
  String get commandLinePanel;

  /// Switch for a cut in a solid: it goes all the way through, whatever the thickness
  ///
  /// In en, this message translates to:
  /// **'Through all'**
  String get solidThroughAll;

  /// Assembly panel: heading over the list of parts that are fitted together.
  ///
  /// In en, this message translates to:
  /// **'Fits'**
  String get assemblyFits;

  /// Assembly panel button, and Undo label: two parts are no longer held together. They stay where they are.
  ///
  /// In en, this message translates to:
  /// **'Remove fit'**
  String get assemblyRemoveFit;

  /// Assembly panel checkbox, and Undo label: the selected parts don't move when others are fitted to them or moved.
  ///
  /// In en, this message translates to:
  /// **'Fixed in place'**
  String get assemblyFixed;

  /// Title of the page that turns a photo of a flat part into outlines, its menu item, and the label of the undo step
  ///
  /// In en, this message translates to:
  /// **'Trace a photo'**
  String get photoTitle;

  /// Heading over the paper size and print button of the sheet with printed squares that parts are photographed on; also its file name
  ///
  /// In en, this message translates to:
  /// **'Marker sheet'**
  String get photoSheet;

  /// Heading over the button that opens the photo; also names the file type in the open dialog
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoFile;

  /// First step before there is a photo
  ///
  /// In en, this message translates to:
  /// **'Print the marker sheet at full size.'**
  String get photoStepPrint;

  /// Second step before there is a photo
  ///
  /// In en, this message translates to:
  /// **'Lay the part flat inside the squares, in soft light from all round. Hard shadows move edges.'**
  String get photoStepLay;

  /// Third step before there is a photo
  ///
  /// In en, this message translates to:
  /// **'Take the photo from above, with all the squares in it.'**
  String get photoStepTake;

  /// Label of a length: what a ruler reads along the line printed across the marker sheet
  ///
  /// In en, this message translates to:
  /// **'Ruler, across'**
  String get photoRulerAcross;

  /// Label of a length: what a ruler reads along the line printed down the marker sheet
  ///
  /// In en, this message translates to:
  /// **'Ruler, down'**
  String get photoRulerDown;

  /// Under the two ruler lengths
  ///
  /// In en, this message translates to:
  /// **'Printers seldom keep to size. Measure the two printed lines and enter what the ruler says.'**
  String get photoRulerHelp;

  /// Label of a slider: how dark something in the photo must be to count as part
  ///
  /// In en, this message translates to:
  /// **'Edge darkness'**
  String get photoEdge;

  /// Label of a dropdown: sizes become multiples of this
  ///
  /// In en, this message translates to:
  /// **'Round sizes to'**
  String get photoRound;

  /// Under the list of sizes
  ///
  /// In en, this message translates to:
  /// **'Click a hole to leave it out.'**
  String get photoLeaveOut;

  /// Button: starts a sheet metal part from the traced outline
  ///
  /// In en, this message translates to:
  /// **'Make sheet metal part'**
  String get photoMakePart;

  /// Button: adds the traced outline to the drawing
  ///
  /// In en, this message translates to:
  /// **'Add to drawing'**
  String get photoPlace;

  /// Message when the picture file can't be decoded
  ///
  /// In en, this message translates to:
  /// **'This picture can\'t be opened here. Try a JPEG or PNG.'**
  String get photoUnreadable;

  /// Message when the marker sheet isn't found in the photo
  ///
  /// In en, this message translates to:
  /// **'The marker sheet wasn\'t found. At least four of its squares must be sharp and in full view.'**
  String get photoNoSheet;

  /// Message when the printed squares don't line up
  ///
  /// In en, this message translates to:
  /// **'The squares don\'t line up. Lay the sheet flat and take the photo again.'**
  String get photoNotFlat;

  /// Message when nothing lies on the sheet
  ///
  /// In en, this message translates to:
  /// **'No part was found on the sheet. Try the edge darkness.'**
  String get photoNoPart;

  /// Message when the part isn't wholly inside the printed squares
  ///
  /// In en, this message translates to:
  /// **'The part runs over the squares. Use a larger sheet, or move the part to the middle.'**
  String get photoCutOff;

  /// List entry: a solid cut out of a sheet metal part.
  ///
  /// In en, this message translates to:
  /// **'Cut {number}'**
  String sheetCut(int number);

  /// Button in the dialog about a 3D scan file: opens it with the units chosen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get scanOpen;

  /// Label of a dropdown in the dialog about a 3D scan file, with units such as millimeters and meters. The file itself doesn't say what its numbers mean.
  ///
  /// In en, this message translates to:
  /// **'Units in the file'**
  String get scanUnits;

  /// Label of a dropdown in the dialog about a 3D scan file: which axis of the file, Y or Z, points up.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get scanUp;

  /// In the dialog about a 3D scan file: how large the scan is with the units chosen.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String scanSize(String size);

  /// In the dialog about a 3D scan file: how many points it has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String scanPoints(int count);

  /// In the dialog about a 3D scan file: how many triangles its surface has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 triangle} other{{count} triangles}}'**
  String scanTriangles(int count);

  /// In the dialog about a 3D scan file with more points than can be held.
  ///
  /// In en, this message translates to:
  /// **'There are too many points, so 1 in {count} is shown.'**
  String scanThinned(int count);

  /// Reason a 3D scan file can't be opened.
  ///
  /// In en, this message translates to:
  /// **'Compressed LAZ scans can’t be opened. Export it as LAS.'**
  String get scanCompressed;

  /// Reason a 3D scan file can't be opened.
  ///
  /// In en, this message translates to:
  /// **'There are no points in it.'**
  String get scanEmpty;

  /// Reason a 3D scan file can't be opened.
  ///
  /// In en, this message translates to:
  /// **'It is damaged, or not a kind of scan DartCAD knows.'**
  String get scanUnreadable;

  /// Added to the message after saving a drawing that shows a 3D scan, when the scan's file isn't in the folder it was saved to. files is a list of file names.
  ///
  /// In en, this message translates to:
  /// **'Keep this scan in the same folder as the drawing: {files}'**
  String scanKeepBeside(String files);

  /// Ribbon tab with the drawing and editing tools used most (AutoCAD: Home).
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get ribbonHome;

  /// Ribbon tab for blocks and imported files (AutoCAD: Insert).
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get ribbonInsert;

  /// Ribbon tab and group for text, dimensions and leaders (AutoCAD: Annotate).
  ///
  /// In en, this message translates to:
  /// **'Annotate'**
  String get ribbonAnnotate;

  /// Ribbon tab for zooming, view directions and visual styles.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get ribbonView;

  /// Ribbon tab for printing, saving and exporting (AutoCAD: Output).
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get ribbonOutput;

  /// Ribbon tab shown while a paper layout is open.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get ribbonLayout;

  /// Ribbon tab shown while a block definition is edited.
  ///
  /// In en, this message translates to:
  /// **'Block editor'**
  String get ribbonBlock;

  /// Tooltip of the button that folds the ribbon away to its tabs.
  ///
  /// In en, this message translates to:
  /// **'Collapse the ribbon'**
  String get ribbonCollapse;

  /// Tooltip of the button that brings the folded ribbon back.
  ///
  /// In en, this message translates to:
  /// **'Expand the ribbon'**
  String get ribbonExpand;

  /// Ribbon group of tools that select, hide and isolate objects.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get ribbonSelection;

  /// Ribbon group of tools that measure and list objects.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get ribbonUtilities;

  /// Ribbon group with Cut, Copy and Paste.
  ///
  /// In en, this message translates to:
  /// **'Clipboard'**
  String get ribbonClipboard;

  /// Ribbon group with leaders, revision clouds and hatches.
  ///
  /// In en, this message translates to:
  /// **'Markup'**
  String get ribbonMarkup;

  /// Ribbon group that joins, subtracts and intersects 3D solids.
  ///
  /// In en, this message translates to:
  /// **'Combine'**
  String get ribbonCombine;

  /// Ribbon group that rounds and bevels the edges of 3D solids.
  ///
  /// In en, this message translates to:
  /// **'Edges'**
  String get ribbonEdges;

  /// Ribbon group with zoom, pan and orbit.
  ///
  /// In en, this message translates to:
  /// **'Navigate'**
  String get ribbonNavigate;

  /// Ribbon group with the tools that draw 3D parts as 2D views.
  ///
  /// In en, this message translates to:
  /// **'2D views'**
  String get ribbonViews2d;

  /// Ribbon group with the tools for viewports on a layout.
  ///
  /// In en, this message translates to:
  /// **'Viewports'**
  String get ribbonViewports;

  /// Tool that copies objects around a center (AutoCAD: ARRAYPOLAR).
  ///
  /// In en, this message translates to:
  /// **'Polar array'**
  String get toolPolarArray;

  /// Tool for a horizontal or vertical dimension (AutoCAD: DIMLINEAR).
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get toolDimLinear;

  /// Tool for a dimension aligned to two points (AutoCAD: DIMALIGNED).
  ///
  /// In en, this message translates to:
  /// **'Aligned'**
  String get toolDimAligned;

  /// Tool for the X or Y coordinate of a point as a dimension (AutoCAD: DIMORDINATE).
  ///
  /// In en, this message translates to:
  /// **'Ordinate'**
  String get toolDimOrdinate;

  /// Tool for dimensions in a row from the last one (AutoCAD: DIMCONTINUE).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get toolDimContinue;

  /// Tool for dimensions from the same start as the last one (AutoCAD: DIMBASELINE).
  ///
  /// In en, this message translates to:
  /// **'Baseline'**
  String get toolDimBaseline;

  /// Tool that shows only the layers of the picked objects (AutoCAD: LAYISO).
  ///
  /// In en, this message translates to:
  /// **'Isolate layers'**
  String get toolLayerIsolate;

  /// Tool that brings back the layers that were isolated away (AutoCAD: LAYUNISO).
  ///
  /// In en, this message translates to:
  /// **'Restore layers'**
  String get toolLayerRestore;

  /// Tool that turns off the layers of the picked objects (AutoCAD: LAYOFF).
  ///
  /// In en, this message translates to:
  /// **'Turn off layers'**
  String get toolLayerOff;

  /// Tool that copies the selected objects to the clipboard, unlike the Copy command.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get toolCopyClip;

  /// Tool that tells the layer, position and size of objects (AutoCAD: LIST).
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get toolList;

  /// Tool that tells the coordinates of a point (AutoCAD: ID).
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get toolCoordinates;

  /// Tool that works out a sum (AutoCAD: CAL).
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get toolCalculator;

  /// Tool that finds text in the drawing.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get toolFind;

  /// Tool that adds a paper layout.
  ///
  /// In en, this message translates to:
  /// **'New layout'**
  String get toolNewLayout;

  /// Tool to work on the model through a viewport of the layout (AutoCAD: MSPACE).
  ///
  /// In en, this message translates to:
  /// **'Model in viewport'**
  String get toolModelSpace;

  /// Tool that rounds an edge of a solid (AutoCAD: FILLETEDGE).
  ///
  /// In en, this message translates to:
  /// **'Fillet edge'**
  String get toolFilletEdge;

  /// Tool that bevels an edge of a solid (AutoCAD: CHAMFEREDGE).
  ///
  /// In en, this message translates to:
  /// **'Chamfer edge'**
  String get toolChamferEdge;

  /// Ribbon group of the sheet metal tools that bend the sheet: flange, hem, jog, corners.
  ///
  /// In en, this message translates to:
  /// **'Bends'**
  String get ribbonBends;

  /// Ribbon group of the sheet metal tools that cut or press the sheet: holes, stamps, louvres.
  ///
  /// In en, this message translates to:
  /// **'Holes and stamps'**
  String get ribbonCutouts;

  /// Title of the dialog that arranges the ribbon, and the button and menu item that open it.
  ///
  /// In en, this message translates to:
  /// **'Customize the ribbon'**
  String get ribbonCustomize;

  /// Line at the top of the dialog that arranges the ribbon.
  ///
  /// In en, this message translates to:
  /// **'Drag tools and sections where you want them, or double-click a tool to add it.'**
  String get ribbonCustomizeHint;

  /// Hint in the field that filters the list of all tools.
  ///
  /// In en, this message translates to:
  /// **'Find a tool'**
  String get ribbonFindTool;

  /// Button: put the chosen tool on the ribbon.
  ///
  /// In en, this message translates to:
  /// **'Add to the ribbon'**
  String get ribbonAdd;

  /// Take a button, section or tab off the ribbon.
  ///
  /// In en, this message translates to:
  /// **'Remove from the ribbon'**
  String get ribbonRemove;

  /// Shows a ribbon button with a large icon.
  ///
  /// In en, this message translates to:
  /// **'Large button'**
  String get ribbonLarge;

  /// Moves a tab, section or button one place up in the list.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get ribbonMoveUp;

  /// Moves a tab, section or button one place down in the list.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get ribbonMoveDown;

  /// Button that adds a ribbon tab, and the name the tab starts with.
  ///
  /// In en, this message translates to:
  /// **'New tab'**
  String get ribbonNewTab;

  /// Button that adds a named group of tools to a ribbon tab, and the name it starts with.
  ///
  /// In en, this message translates to:
  /// **'New section'**
  String get ribbonNewGroup;

  /// Tick box beside a ribbon tab.
  ///
  /// In en, this message translates to:
  /// **'Show this tab'**
  String get ribbonShowTab;

  /// Right-click menu of a ribbon tab.
  ///
  /// In en, this message translates to:
  /// **'Hide this tab'**
  String get ribbonHideTab;

  /// Puts back the ribbon as it was before any change by the user.
  ///
  /// In en, this message translates to:
  /// **'Reset to standard'**
  String get ribbonReset;

  /// Submenu of the File menu: whether the interface is light or dark.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// Choice in the Theme menu: a light interface.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Choice in the Theme menu: a dark interface.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Sheet metal tool: presses a long groove with round ends into the selected piece, to stiffen it.
  ///
  /// In en, this message translates to:
  /// **'Bead'**
  String get sheetAddBead;

  /// List entry: a bead, a long groove pressed into the sheet to stiffen it.
  ///
  /// In en, this message translates to:
  /// **'Bead {number}'**
  String sheetBead(int number);

  /// Dropdown: the shape of a bead's cross-section.
  ///
  /// In en, this message translates to:
  /// **'Cross-section'**
  String get sheetSection;

  /// Choice for the cross-section of a bead: one arc from side to side.
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get sheetSectionRound;

  /// Choice for the cross-section of a bead: two walls with a flat bottom between them.
  ///
  /// In en, this message translates to:
  /// **'Flat bottom'**
  String get sheetSectionFlat;

  /// Choice for the cross-section of a bead: two walls that meet in a bend, like the letter V.
  ///
  /// In en, this message translates to:
  /// **'V-shaped'**
  String get sheetSectionV;

  /// In the menu of a document tab: shows the tab in a window of its own.
  ///
  /// In en, this message translates to:
  /// **'Move to new window'**
  String get moveToNewWindow;

  /// File menu: opens another, empty window of the app (desktop).
  ///
  /// In en, this message translates to:
  /// **'New window'**
  String get newWindow;

  /// Tab menu: shows the same drawing a second time, so that its model and a sheet can be seen side by side.
  ///
  /// In en, this message translates to:
  /// **'New view of this drawing'**
  String get newView;

  /// Shown over the 3D view while a part is being changed there, before a button that ends it. The name is that of its block, such as PART1.
  ///
  /// In en, this message translates to:
  /// **'Editing {name}'**
  String partEditing(String name);

  /// Title of the page that turns a photo or scan of a drawing on paper into lines, its menu item, and the label of the undo step
  ///
  /// In en, this message translates to:
  /// **'Trace a drawing'**
  String get paperTitle;

  /// First step before there is a photo
  ///
  /// In en, this message translates to:
  /// **'Open a scan, or a photo taken from above with all four corners of the paper in it.'**
  String get paperStepTake;

  /// Second step before there is a photo
  ///
  /// In en, this message translates to:
  /// **'Choose the paper size, or enter the true length of one line.'**
  String get paperStepSize;

  /// Choice of paper size: none of those listed
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get paperOther;

  /// Button: shows the photo with handles on the corners of the paper
  ///
  /// In en, this message translates to:
  /// **'Move corners'**
  String get paperCorners;

  /// Button: goes by the corners as they are placed now
  ///
  /// In en, this message translates to:
  /// **'Use these corners'**
  String get paperUseCorners;

  /// While the corners can be dragged
  ///
  /// In en, this message translates to:
  /// **'Drag each handle near a corner of the paper. It then moves to the paper\'s edge.'**
  String get paperCornersHelp;

  /// Label of a slider: makes straight what was drawn by hand
  ///
  /// In en, this message translates to:
  /// **'Smooth wobbly lines'**
  String get paperSmooth;

  /// Label of a tick box: whether text comes along, as lines
  ///
  /// In en, this message translates to:
  /// **'Keep letters'**
  String get paperLetters;

  /// Label of the length of the selected line
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get paperLength;

  /// Label of the size of the selected circle
  ///
  /// In en, this message translates to:
  /// **'Diameter'**
  String get paperDiameter;

  /// Label of the size of the selected arc
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get paperRadius;

  /// Under the length of the selected line
  ///
  /// In en, this message translates to:
  /// **'Click a line and enter its true length to set the scale.'**
  String get paperSizeHelp;

  /// Message when no lines are found
  ///
  /// In en, this message translates to:
  /// **'No lines were found. Try the edge darkness.'**
  String get paperNoLines;

  /// Sheet metal tool: presses a rib into the selected bend, from one side of it to the other, to keep it from opening.
  ///
  /// In en, this message translates to:
  /// **'Stiffener'**
  String get sheetAddStiffener;

  /// List entry: a stiffener, a rib pressed into a bend.
  ///
  /// In en, this message translates to:
  /// **'Stiffener {number}'**
  String sheetStiffener(int number);

  /// Number field: where the middle of a stiffener is along its bend.
  ///
  /// In en, this message translates to:
  /// **'Distance along bend'**
  String get sheetAlongBend;

  /// Number field: how far a stiffener reaches along both sides of its bend, measured inside from the corner.
  ///
  /// In en, this message translates to:
  /// **'Length of each side'**
  String get sheetStiffenerLength;

  /// Ribbon group that moves, turns, scales, mirrors and copies objects in space.
  ///
  /// In en, this message translates to:
  /// **'Modify in 3D'**
  String get ribbonModify3d;

  /// Ribbon button (ROTATE3D): turns objects about any line in space.
  ///
  /// In en, this message translates to:
  /// **'Rotate about line'**
  String get ribbonRotateAxis;

  /// Button and title of the table of sizes with names that formulas in a part can use
  ///
  /// In en, this message translates to:
  /// **'Named sizes'**
  String get namedSizes;

  /// Above the table of named sizes. Keep the formula as it is, but the word width may be translated
  ///
  /// In en, this message translates to:
  /// **'A size can be a number, a name or a formula, such as width / 2 - 1.5. Change it here and everything that uses it follows.'**
  String get namedSizesHint;

  /// Heading of the column with the number or formula of a named size
  ///
  /// In en, this message translates to:
  /// **'Size or formula'**
  String get namedSizesFormula;

  /// Heading of the column with what the formula of a named size gives
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get namedSizesValue;

  /// Dropdown: what the flat length of the bends is worked out by: a K-factor, DIN 6935 or a bend table.
  ///
  /// In en, this message translates to:
  /// **'Unfold by'**
  String get sheetBendRule;

  /// Dropdown under a chosen bend table: what bends that aren't in the table are worked out by.
  ///
  /// In en, this message translates to:
  /// **'Other bends'**
  String get sheetOtherBends;

  /// Button: opens the table of measured bends, which has this many rows.
  ///
  /// In en, this message translates to:
  /// **'Edit bend table ({count})…'**
  String sheetEditBendTable(int count);

  /// Note: this many bends of the part aren't covered by the bend table.
  ///
  /// In en, this message translates to:
  /// **'Bends not in the table: {count}'**
  String sheetBendsNotInTable(int count);

  /// Text above the table of measured bends.
  ///
  /// In en, this message translates to:
  /// **'Bends you have measured, for each thickness, inside radius and angle. Radii and angles in between are worked out.'**
  String get sheetBendTableHelp;

  /// Button: reads the table from a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Import CSV…'**
  String get importCsv;

  /// Button: saves the table as a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Export CSV…'**
  String get exportCsv;

  /// Why a CSV file can't be read. Keep the six column names in English, because the file has them so.
  ///
  /// In en, this message translates to:
  /// **'The first line has to name the columns: Thickness, Radius, Angle, and K-factor, Allowance or Deduction.'**
  String get sheetBendTableColumns;

  /// Why a CSV file can't be read.
  ///
  /// In en, this message translates to:
  /// **'Line {line} is not a bend.'**
  String sheetBendTableLine(int line);

  /// Title of the panel that lists the 3D parts of the drawing and the steps each was made in.
  ///
  /// In en, this message translates to:
  /// **'Parts and history'**
  String get history3d;

  /// Hint of the field that filters that list.
  ///
  /// In en, this message translates to:
  /// **'Filter parts and steps'**
  String get historyFilterHint;

  /// Shown in that list for a drawing without 3D parts.
  ///
  /// In en, this message translates to:
  /// **'This drawing has no 3D parts.'**
  String get historyNone;

  /// Shown in that list when the filter finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No part or step matches.'**
  String get historyNoMatch;

  /// Menu item: opens a 3D part to edit it.
  ///
  /// In en, this message translates to:
  /// **'Edit part'**
  String get historyEditPart;

  /// Hides a 3D part in the drawing.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get historyHide;

  /// Shows a hidden 3D part again.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get historyShow;

  /// Tool that adds a 3D scan file (a point cloud or mesh) to the open drawing, and the label of the undo step
  ///
  /// In en, this message translates to:
  /// **'Add a 3D scan'**
  String get scanAdd;

  /// Names the file type in the open dialog for 3D scan files
  ///
  /// In en, this message translates to:
  /// **'3D scans'**
  String get scanFileType;

  /// Ribbon group with the tools for 3D scans: add, line up, slice
  ///
  /// In en, this message translates to:
  /// **'3D scans'**
  String get ribbonScans;

  /// Entry in the File menu and title of its dialog, about letting AI agents such as Claude use the app. MCP is the name of the protocol and stays as it is.
  ///
  /// In en, this message translates to:
  /// **'AI agents (MCP)'**
  String get agents;

  /// Label of an on/off switch in the AI agents dialog.
  ///
  /// In en, this message translates to:
  /// **'Let agents on this computer use DartCAD'**
  String get agentsAllow;

  /// Explanation under the switch in the AI agents dialog.
  ///
  /// In en, this message translates to:
  /// **'Only programs on this computer that have the key can connect. DartCAD asks you before an agent replaces a file.'**
  String get agentsAbout;

  /// In the AI agents dialog, above a command to copy. Claude Code is a product name.
  ///
  /// In en, this message translates to:
  /// **'To connect Claude Code, run this once in a terminal:'**
  String get agentsConnect;

  /// Button in the AI agents dialog: copies the command for the terminal.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get agentsCopy;

  /// Button in the AI agents dialog: makes a new secret key, so that programs with the old one can no longer connect.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get agentsNewKey;

  /// Error in the AI agents dialog.
  ///
  /// In en, this message translates to:
  /// **'Agents can\'t connect: {error}'**
  String agentsFailed(String error);

  /// Title of the question shown when an AI agent is about to save over a file.
  ///
  /// In en, this message translates to:
  /// **'Let the agent replace this file?'**
  String get agentsReplaceTitle;

  /// Question shown when an AI agent is about to save over a file. {path} is the file.
  ///
  /// In en, this message translates to:
  /// **'An agent wants to save over {path}. What the file holds now would be lost.'**
  String agentsReplaceBody(String path);

  /// Viewports panel: the side a viewport shows the model from, when it is none of the usual ones.
  ///
  /// In en, this message translates to:
  /// **'Other view'**
  String get viewportOtherView;

  /// Viewports panel: makes a viewport show the model the way model space was last turned.
  ///
  /// In en, this message translates to:
  /// **'Current 3D view'**
  String get viewportCurrentView;

  /// Hint of the field that filters the list of viewports.
  ///
  /// In en, this message translates to:
  /// **'Find a viewport'**
  String get viewportsFilter;

  /// Shown in the Viewports panel of an empty layout.
  ///
  /// In en, this message translates to:
  /// **'This layout has no viewports yet.'**
  String get viewportsNone;

  /// Shown in the Viewports panel when nothing fits what was typed in the filter.
  ///
  /// In en, this message translates to:
  /// **'No viewport matches.'**
  String get viewportsNoMatch;

  /// Shown in the Viewports panel while model space is on screen.
  ///
  /// In en, this message translates to:
  /// **'Open a layout to see its viewports.'**
  String get viewportsOnLayout;

  /// Button in the Viewports panel: centres the model in a viewport, at the largest usual scale at which all of it shows.
  ///
  /// In en, this message translates to:
  /// **'Show all of the model'**
  String get viewportShowAll;

  /// Button in the Viewports panel: goes into the viewport, to work on the model from the layout.
  ///
  /// In en, this message translates to:
  /// **'Work inside'**
  String get viewportWorkInside;

  /// Size of an extrusion: how far its sides are off upright, as an angle.
  ///
  /// In en, this message translates to:
  /// **'Slant'**
  String get solidSlant;

  /// Size of a slanted extrusion: which way it leans, as an angle from the X axis.
  ///
  /// In en, this message translates to:
  /// **'Slant direction'**
  String get solidSlantDirection;

  /// Tick box of a loft: curved sides through all of its outlines instead of straight ones.
  ///
  /// In en, this message translates to:
  /// **'Smooth sides'**
  String get solidSmooth;

  /// Tick box of a smooth loft: its sides start square to the lowest outline.
  ///
  /// In en, this message translates to:
  /// **'Square at the bottom'**
  String get solidSquareStart;

  /// Tick box of a smooth loft: its sides end square to the highest outline.
  ///
  /// In en, this message translates to:
  /// **'Square at the top'**
  String get solidSquareEnd;

  /// Tool that adds the 3D parts in a STEP, IGES or SAT file to the open drawing, and the label of the undo step
  ///
  /// In en, this message translates to:
  /// **'Add a STEP, IGES or SAT file'**
  String get stepAdd;

  /// Names the file type in the open dialog for STEP, IGES and SAT files, three formats for 3D parts
  ///
  /// In en, this message translates to:
  /// **'STEP, IGES and SAT files'**
  String get stepFileType;

  /// Error when renaming a block with 3D parts in it from the parts list to the name of another block
  ///
  /// In en, this message translates to:
  /// **'There is already a block with that name.'**
  String get blockNameTaken;

  /// Hint of the field that filters the list of blocks.
  ///
  /// In en, this message translates to:
  /// **'Find a block'**
  String get blocksFilter;

  /// Shown in the Blocks panel when nothing fits what was typed in the filter.
  ///
  /// In en, this message translates to:
  /// **'No block matches.'**
  String get blocksNoMatch;

  /// Tooltip of the button at the end of a row in the Blocks panel that opens its menu.
  ///
  /// In en, this message translates to:
  /// **'Block options'**
  String get blockOptions;

  /// Tooltip of the number beside a block in the Blocks panel: how many copies of it the whole drawing has, also inside other blocks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not used in the drawing} one{Placed once in the drawing} other{Placed {count} times in the drawing}}'**
  String blockPlaced(int count);

  /// Number field of a ruled shell: how much one bend turns at most where the outline is an arc. A smaller angle makes more bends.
  ///
  /// In en, this message translates to:
  /// **'Turn per bend in arcs (°)'**
  String get sheetShellStep;

  /// Number field of a ruled shell: the direction, seen from above, of the side that its seam is on.
  ///
  /// In en, this message translates to:
  /// **'Seam faces (°)'**
  String get sheetShellSeam;

  /// Tick box of a ruled shell: its two outlines are the outer side of the sheet instead of the inner side.
  ///
  /// In en, this message translates to:
  /// **'Outlines are the outer side'**
  String get sheetShellOutside;

  /// Title of the panel, and of the group in the ribbon, for external references: other drawing files shown in this one.
  ///
  /// In en, this message translates to:
  /// **'External references'**
  String get linksTitle;

  /// Button that reads the files of all external references again.
  ///
  /// In en, this message translates to:
  /// **'Reload all'**
  String get linksReload;

  /// Menu item: opens the file of an external reference in a tab of its own.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get linkOpen;

  /// Menu item: picks the file of an external reference that was not found, or another one.
  ///
  /// In en, this message translates to:
  /// **'Find file…'**
  String get linkFind;

  /// Menu item: makes an external reference a normal block of the drawing, which no longer follows the file.
  ///
  /// In en, this message translates to:
  /// **'Make part of this drawing'**
  String get linkBind;

  /// State of an external reference in a list: its file was written since it was read.
  ///
  /// In en, this message translates to:
  /// **'File has changed'**
  String get linkChanged;

  /// State of an external reference in a list: there is no such file.
  ///
  /// In en, this message translates to:
  /// **'File not found'**
  String get linkMissing;

  /// State of an external reference in a list: it is in a folder that the app does not read by itself until the person has picked a file there.
  ///
  /// In en, this message translates to:
  /// **'In a folder not opened before: use Find file'**
  String get linkOutside;

  /// State of an external reference in a list: the file is there but cannot be read.
  ///
  /// In en, this message translates to:
  /// **'File can’t be read'**
  String get linkUnreadable;

  /// Notice with a Reload button when files of external references were written by someone else. names lists the references.
  ///
  /// In en, this message translates to:
  /// **'Files have changed: {names}'**
  String linksChanged(String names);

  /// Note after external references were read again. names lists them.
  ///
  /// In en, this message translates to:
  /// **'Loaded again: {names}'**
  String linksReloaded(String names);

  /// Notice when external references could not be read. names lists them.
  ///
  /// In en, this message translates to:
  /// **'Referenced files not loaded: {names}'**
  String linksNotFound(String names);

  /// Button of a notice: opens the panel with the external references.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get linksShow;

  /// Notice when the drawing itself is picked as an external reference.
  ///
  /// In en, this message translates to:
  /// **'A drawing can’t show itself.'**
  String get linkSelf;

  /// Label of a choice in a panel: how the size of a chamfer on a solid is given. The choices are Equal distances, Two distances, and Distance and angle.
  ///
  /// In en, this message translates to:
  /// **'Size by'**
  String get chamferBy;

  /// Choice for a chamfer: the same distance along both faces.
  ///
  /// In en, this message translates to:
  /// **'Equal distances'**
  String get chamferEqual;

  /// Choice for a chamfer: another distance along each of the two faces.
  ///
  /// In en, this message translates to:
  /// **'Two distances'**
  String get chamferTwo;

  /// Choice for a chamfer: a distance along one face, and the angle of the cut to that face.
  ///
  /// In en, this message translates to:
  /// **'Distance and angle'**
  String get chamferAngle;

  /// Button and menu item: measures the first distance of a chamfer along the other face.
  ///
  /// In en, this message translates to:
  /// **'Swap sides'**
  String get chamferSwap;

  /// Size of a chamfer: how far it is cut back along the second face.
  ///
  /// In en, this message translates to:
  /// **'Second distance'**
  String get chamferSecond;

  /// Tool that puts a screw thread on a hole or a round bar of a solid, and the name of that step in the history (AutoCAD: none, nanoCAD: 3D Thread).
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get toolThread;

  /// Label of a choice in a panel: which standard screw thread, such as M6 or M10x1.
  ///
  /// In en, this message translates to:
  /// **'Thread size'**
  String get threadSize;

  /// Size of a screw thread: from one turn to the next.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get threadPitch;

  /// Setting of a screw thread: whether it goes all the way along the hole or bar.
  ///
  /// In en, this message translates to:
  /// **'Whole length'**
  String get threadWhole;

  /// Button and menu item: takes the screw thread off a solid.
  ///
  /// In en, this message translates to:
  /// **'Remove thread'**
  String get threadRemove;

  /// Entry in the File menu and title of a panel with frame rates, memory use and a log, for finding faults in the app. What the panel says stays English.
  ///
  /// In en, this message translates to:
  /// **'Developer tools'**
  String get devTools;

  /// List entry: a solid, such as a welded stud, joined to a sheet metal part.
  ///
  /// In en, this message translates to:
  /// **'Joined solid {number}'**
  String sheetBody(int number);

  /// Choice of a screw thread for a hole: a plain hole without one.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get threadNone;

  /// Step in the history of a solid: a flat face of it that was pulled out.
  ///
  /// In en, this message translates to:
  /// **'Pulled face'**
  String get solidPulled;

  /// Step in the history of a solid: a flat face of it that was pushed in.
  ///
  /// In en, this message translates to:
  /// **'Pushed face'**
  String get solidPushed;

  /// Button that shows the 3D view whole again after 3DCLIP cut it open.
  ///
  /// In en, this message translates to:
  /// **'Stop cutting open'**
  String get cutViewOff;

  /// Button and menu item: makes a solid that was hollowed out full again.
  ///
  /// In en, this message translates to:
  /// **'Fill it again'**
  String get shellRemove;

  /// Row in the properties panel for parts.
  ///
  /// In en, this message translates to:
  /// **'Density (g/cm³)'**
  String get propDensity;

  /// Row in the properties panel for parts.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get propWeight;

  /// Title after an unexpected exit.
  ///
  /// In en, this message translates to:
  /// **'DartCAD crashed last time'**
  String get crashTitle;

  /// Consent question above the complete crash note.
  ///
  /// In en, this message translates to:
  /// **'Send this note to help fix it? This is everything that gets sent.'**
  String get crashQuestion;

  /// Button to send the displayed note.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get crashSend;

  /// Button to delete the note locally.
  ///
  /// In en, this message translates to:
  /// **'Don\'t send'**
  String get crashDecline;

  /// Notice after a successful submission.
  ///
  /// In en, this message translates to:
  /// **'Crash note sent'**
  String get crashSent;

  /// Failure to send a crash note.
  ///
  /// In en, this message translates to:
  /// **'The note couldn\'t be sent. Check your connection and try again.'**
  String get crashFailure;

  /// Link to the privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// Title for an uncaught web error from the previous session.
  ///
  /// In en, this message translates to:
  /// **'DartCAD ran into an error last time'**
  String get crashWebTitle;

  /// File menu and tool that save a separate DWG copy.
  ///
  /// In en, this message translates to:
  /// **'Save as DWG…'**
  String get saveAsDwg;

  /// First DWG export warning, shown once per drawing.
  ///
  /// In en, this message translates to:
  /// **'Saving as DWG is new. Check the copy in the CAD program you plan to use before you rely on it.'**
  String get dwgCheckFile;

  /// Title above the file name when the chosen DWG is open.
  ///
  /// In en, this message translates to:
  /// **'This file is open'**
  String get dwgInUse;

  /// Button to reopen the file picker for a DWG copy.
  ///
  /// In en, this message translates to:
  /// **'Choose another name'**
  String get dwgChooseAnother;

  /// DWG warning for transparency that cannot be preserved.
  ///
  /// In en, this message translates to:
  /// **'Objects and layers that lose transparency'**
  String get dwgTransparency;

  /// DWG warning for omitted clipping boundaries.
  ///
  /// In en, this message translates to:
  /// **'Clip boundaries'**
  String get dwgClip;

  /// DWG warning for lost associations such as dimensions following an object.
  ///
  /// In en, this message translates to:
  /// **'Links between objects'**
  String get dwgLinks;

  /// DWG warning about edits still in the part editor.
  ///
  /// In en, this message translates to:
  /// **'The copy will not include all part edits.'**
  String get dwgPartEdits;

  /// Data from another program or an unknown object in a DWG.
  ///
  /// In en, this message translates to:
  /// **'Data stored by other programs that DartCAD doesn\'t show'**
  String get dwgOtherData;

  /// Title of the DWG copy confirmation.
  ///
  /// In en, this message translates to:
  /// **'Save a DWG copy?'**
  String get dwgCopyTitle;

  /// DWG copy warning. Followed by a count of affected items.
  ///
  /// In en, this message translates to:
  /// **'Colors changed to the nearest of 255 standard colors'**
  String get dwgNearestColor;

  /// DWG copy warning. Followed by a count of affected items.
  ///
  /// In en, this message translates to:
  /// **'Renamed items'**
  String get dwgRenamed;

  /// DWG copy warning. Followed by a count of affected items.
  ///
  /// In en, this message translates to:
  /// **'Viewport layer settings'**
  String get dwgViewportLayers;

  /// DWG copy warning. Followed by a count of affected items.
  ///
  /// In en, this message translates to:
  /// **'3D solids kept as edges only'**
  String get dwgSolidEdges;

  /// DWG copy warning. Followed by a count of affected items.
  ///
  /// In en, this message translates to:
  /// **'Faces of 3D solids'**
  String get dwgSolidFaces;

  /// After saving a DWG copy, list the external drawings whose paths could not be verified.
  ///
  /// In en, this message translates to:
  /// **'Could not verify these reference paths in the copy\n{names}'**
  String dwgCheckLinks(String names);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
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
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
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
            return AppLocalizationsEnAu();
          case 'GB':
            return AppLocalizationsEnGb();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'id':
      return AppLocalizationsId();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'th':
      return AppLocalizationsTh();
    case 'tr':
      return AppLocalizationsTr();
    case 'uk':
      return AppLocalizationsUk();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
