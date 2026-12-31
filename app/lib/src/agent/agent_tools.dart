import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data' show Float64List;
import 'dart:ui' as ui;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/app_l10n.dart';
import '../devtools.dart';
import '../notices.dart';
import '../parts.dart';
import '../sheet_metal_model.dart';
import '../sheet_tool_actions.dart';
import '../sheet_toolbar.dart';
import '../solid_model.dart';
import '../tools.dart';
import 'agent_access.dart';
import 'agent_commands.dart';
import 'agent_files.dart';
import 'agent_objects.dart';
import 'agent_parts.dart';
import 'agent_screen.dart';

part 'agent_picture.dart';
part 'agent_properties.dart';
part 'agent_layers.dart';
part 'agent_geometry.dart';

/// What an agent is told about the app when it connects.
const agentInstructions =
    'DartCAD is a CAD program that the person has open on this computer. '
    'These tools work in its window, in the drawing the person sees, and '
    'every edit can be undone with the command U. Use list_windows and pass '
    'window on each call to target a particular window. '
    'Every tool of the app is a command, as in AutoCAD: find it with '
    'list_commands and run it with run_command, giving points, numbers and '
    'options in the order the command asks for them. The answer says what the '
    'command wants next, what it reported and which objects changed. '
    'Read the drawing with get_state and list_objects, and check your work '
    'with get_picture. Dialogs, panels, menus and pages are used with '
    'list_controls and use_control. Pick faces and edges with list_geometry '
    'and pass their ids to run_command. '
    'Lengths are in drawing units, angles in degrees, '
    'counter-clockwise from the x axis. '
    'Sheet metal parts and solids are read and changed by their steps and '
    'sizes with get_part and change_part.';

/// What a tool answers.
class AgentAnswer {
  const AgentAnswer(this.json, {this.picture, this.isError = false});
  AgentAnswer.error(String message, [Map<String, Object?> more = const {}])
    : this({'error': message, ...more}, isError: true);

  final Map<String, Object?> json;

  /// A PNG.
  final Uint8List? picture;
  final bool isError;
}

/// Something that can't be done as asked, with what to tell the agent.
class AgentRefusal implements Exception {
  const AgentRefusal(this.message);
  final String message;

  @override
  String toString() => message;
}

/// A tool an agent can call.
class AgentTool {
  const AgentTool({
    required this.name,
    required this.title,
    required this.description,
    required this.call,
    this.inputs = const {},
    this.required = const [],
    this.readOnly = false,
  });

  final String name, title, description;

  /// The JSON schema of each input, by name.
  final Map<String, Object?> inputs;
  final List<String> required;
  final bool readOnly;
  final Future<AgentAnswer> Function(Map<String, dynamic> inputs) call;
}

/// The tools agents have.
///
/// There is none for each command. [_listCommands] and [_runCommand] go by
/// the lists the app itself goes by, so that a new command is there for
/// agents without anything being done here.
class AgentTools {
  AgentTools(this._access);

  final AgentAccess _access;
  final _objects = AgentObjects();
  final _geometry = Expando<_Geometry>();
  final _pictures = _PictureScenes();
  final screen = AgentScreen();

  /// Calls run one after another, in the order they came.
  Future<void> _last = Future.value();

  static const _pointerWarning =
      'Drawing points in a boxed window picture are not screen points. '
      'Run ZOOM first, then take a plain window picture without box for use_pointer.';
  static const _layerDefaults =
      'Omitted layer fields mean color 7, Continuous, default lineweight, '
      'opaque, on, thawed, unlocked, plotted and not current.';

  late final List<AgentTool> all = [
    _tool(
      'list_windows',
      'List windows',
      'Open windows with stable ids. Without window, calls use the front '
          'window or the newest when another app is in front.',
      (_) async => AgentAnswer({
        'windows': [
          for (final w in _access.windows)
            {
              'id': _access.idOf(w),
              'front': w.isFront,
              'default': w == _access.window,
              'drawing': ?w.shownTab?.title,
              'tabs': [for (final t in w.openTabs) t.title],
            },
        ],
      }),
      readOnly: true,
    ),
    _tool(
      'get_state',
      'See what is open',
      'The open drawings, and of the one on screen: format, units, layers, '
          'layouts, selection, the running command with what it wants, and '
          'the latest lines of the command line. $_layerDefaults',
      _getState,
      readOnly: true,
    ),
    _tool(
      'change_layer',
      'Set a layer',
      'Give name and properties to change together. create true adds a new '
          'layer and makes it current unless current is false. rename moves all '
          'objects. Reference layer overrides belong to this drawing. $_layerDefaults',
      _changeLayer,
      inputs: _layerFields,
      required: ['name'],
    ),
    _tool(
      'list_commands',
      'List commands',
      'Every command of the app with what it does and whether it can be used '
          'now. Give find to search their names and descriptions.',
      _listCommands,
      readOnly: true,
      inputs: {
        'find': {
          'type': 'string',
          'description': 'Words to look for, such as "flange" or "zoom".',
        },
      },
    ),
    _tool(
      'list_geometry',
      'List part faces and edges',
      'Give the object id of a placed solid or sheet metal part. Positions '
          'are in drawing coordinates. Sheet edges are bend targets. Mesh areas '
          'and curved lengths marked approximate are estimates. Pass ids to '
          'run_command geometry before editing. List again after any edit.',
      _listGeometry,
      readOnly: true,
      required: ['object'],
      inputs: {
        'object': {'type': 'integer'},
        'type': {
          'type': 'string',
          'enum': ['face', 'edge'],
        },
        'limit': {'type': 'integer', 'minimum': 1, 'maximum': 500},
        'offset': {'type': 'integer', 'minimum': 0},
      },
    ),
    _tool(
      'run_command',
      'Run a command',
      'Runs a command and answers what it asks for, as typed on the command '
          'line. Leave command out to go on with the one that is running. '
          'Each input is one answer: a point "10,20" or "10,20,5"; a point '
          'from the last one "@30,0" or "@50<45"; a number; an option such as '
          '"Close"; text; "#12" for the object with the id 12 where the '
          'command wants objects; or "" for Enter, which ends a selection or '
          'the command. Most commands that change objects also take what was '
          'selected before, skipping selection. selection gives the first 20 ids '
          'of selection_count. Use list_objects selected true for more. Clear it '
          'with select_objects ids []. TEXT takes another line until "". '
          'BOX and similar solids use defaults immediately. Example: command "LINE", '
          'inputs ["0,0", "100,0", "@0,50", ""].',
      _runCommand,
      inputs: {
        'geometry': {
          'type': 'array',
          'minItems': 1,
          'items': {'type': 'string'},
          'description':
              'IDs from list_geometry on one part, or two parts for ASSEMBLY. PRESSPULL takes one face and distance, '
              'SHELL takes faces and wall thickness (optional Closed first), in inputs. '
              'FILLETEDGE, CHAMFEREDGE and THREAD take edges at editor defaults. '
              'Sheet tools take one edge or face. SMADDEDGE also needs a flange step in inputs.',
        },

        'command': {
          'type': 'string',
          'description': 'Its name or short name, from list_commands.',
        },
        'inputs': {
          'type': 'array',
          'items': {'type': 'string'},
          'description': 'Answers to its prompts, in order.',
        },
      },
    ),
    _tool(
      'cancel_command',
      'Cancel the command',
      'Ends the running command, as Esc does.',
      _cancelCommand,
    ),
    _tool(
      'list_objects',
      'List objects',
      'The objects of the space on screen (model space, a layout or a block) '
          'with their id, kind, layer, position, size and bounds. Ids stay '
          'the same while an object is edited. z_range gives the min and max Z '
          'of the drawn geometry including insert transforms. bounds is the '
          'conservative pick box. text_bounds measures laid-out width and cap '
          'height (full layout for MTEXT), not individual glyph outlines. '
          'An omitted object lineweight means ByLayer. '
          'Other spaces have negative read-only ids. List again after opening.',
      _listObjects,
      readOnly: true,
      inputs: {
        'block': {
          'type': 'string',
          'description': 'Definition in block coordinates, before insertion.',
        },
        'space': {
          'type': 'string',
          'description': 'Model or layout name, in its own coordinates.',
        },
        'ids': {
          'type': 'array',
          'items': {'type': 'integer'},
          'description': 'Only these.',
        },
        'kind': {
          'type': 'string',
          'description': 'Only this kind, such as line, circle or insert.',
        },
        'layer': {'type': 'string', 'description': 'Only on this layer.'},
        'text': {
          'type': 'string',
          'description': 'Only objects with this in their text.',
        },
        'selected': {
          'type': 'boolean',
          'description': 'Only what is selected.',
        },
        'offset': {
          'type': 'integer',
          'minimum': 0,
          'description': 'How many to pass over.',
        },
        'limit': {
          'type': 'integer',
          'minimum': 1,
          'maximum': 500,
          'description': 'How many to give, 100 if left out.',
        },
      },
    ),
    _tool(
      'set_properties',
      'Edit objects by id',
      'Apply the same Properties fields to all ids as one edit. Coordinates '
          'are in object axes, angles in degrees. Give font alone, or material, '
          'density and finish together for part definitions (all instances).',
      _setProperties,
      required: ['ids', 'properties'],
      inputs: {
        'ids': {
          'type': 'array',
          'items': {'type': 'integer'},
          'minItems': 1,
        },
        'properties': {
          'type': 'object',
          'additionalProperties': false,
          'properties': {
            ..._appearance,
            for (final key in [
              'layer',
              'text',
              'style',
              'font',
              'name',
              'direction',
              'tag',
              'prompt',
              'material',
              'finish',
            ])
              key: _string,
            for (final key in [
              'x',
              'y',
              'start_x',
              'start_y',
              'end_x',
              'end_y',
              'center_x',
              'center_y',
              'radius',
              'diameter',
              'start_angle',
              'end_angle',
              'rotation',
              'width',
              'height',
              'scale_x',
              'scale_y',
              'scale',
              'density',
            ])
              key: {'type': 'number'},
            for (final key in ['closed', 'hidden', 'constant', 'on', 'locked'])
              key: _flag,
            'attributes': {'type': 'object', 'description': 'Text by tag.'},
          },
        },
      },
    ),
    _tool(
      'select_objects',
      'Select objects',
      'Selects the objects with these ids in place of what is selected. No '
          'ids selects nothing.',
      _selectObjects,
      inputs: {
        'ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'add': {
          'type': 'boolean',
          'description': 'Keep what is selected already.',
        },
      },
      required: ['ids'],
    ),
    _tool(
      'get_picture',
      'Take a picture',
      'A picture of the drawing as it is on screen, or of the whole window '
          'with its panels and dialogs. With box, render the drawing off screen '
          'without moving the view. In 3D this frames the box in parallel '
          'projection from the current or specified direction. $_pointerWarning',
      _getPicture,
      readOnly: true,
      inputs: {
        'direction': {
          'type': 'string',
          'enum': _directions.keys.toList(),
          'description': 'With box, look from this 3D direction.',
        },
        'z_range': {
          'type': 'array',
          'items': {'type': 'number'},
          'minItems': 2,
          'maxItems': 2,
          'description': 'Min and max Z to frame. Defaults to scene height.',
        },
        'of': {
          'type': 'string',
          'enum': ['drawing', 'window'],
          'description': 'The drawing if left out.',
        },
        'box': {
          'type': 'array',
          'items': {'type': 'number'},
          'minItems': 4,
          'maxItems': 4,
          'description': 'min x, min y, max x, max y, in drawing units.',
        },
      },
    ),
    _tool(
      'show_drawing',
      'Show another drawing or space',
      'Brings an open file to the front by its number in get_state, or shows '
          'one of the spaces of the drawing: "Model" or the name of a layout.',
      _showDrawing,
      inputs: {
        'tab': {'type': 'integer', 'minimum': 1},
        'space': {'type': 'string'},
      },
    ),
    _tool(
      'get_devtools',
      'See speed and log',
      'What the developer tools (F12) show, for finding faults and what is '
          'slow: frame times, memory, how long the parts of the viewer take, '
          'facts on the drawing and the app, and the log with errors, '
          'commands and slow work. Give find to search the log.',
      _getDevTools,
      readOnly: true,
      inputs: {
        'find': {
          'type': 'string',
          'description': 'Words that the lines of the log must have.',
        },
        'errors_only': {'type': 'boolean'},
        'lines': {
          'type': 'integer',
          'minimum': 0,
          'maximum': 1000,
          'description': 'How many lines at most, the newest. 100 if left out.',
        },
      },
    ),
    _tool(
      'list_controls',
      'List what is on screen',
      'The buttons, fields, switches, menu items and texts on screen, with '
          'their id, label, value and place, and row for what a value in a '
          'panel is called. When a dialog, menu or page is '
          'open it is what is on that. Use it for what has no command: '
          'dialogs, the Properties and Layers panels, the parts tree.',
      _listControls,
      readOnly: true,
      inputs: {
        'find': {
          'type': 'string',
          'description': 'Only those with this in their label or value.',
        },
        'texts': {
          'type': 'boolean',
          'description': 'False leaves out what can only be read.',
        },
        'offset': {'type': 'integer', 'minimum': 0},
      },
    ),
    _tool(
      'use_control',
      'Press or fill in a control',
      'Presses a control, or puts value in a field. Answers with what came '
          'on screen because of it, such as a menu or a dialog.',
      _useControl,
      inputs: {
        'control': {
          'type': ['integer', 'string'],
          'description':
              'Its id from list_controls, or its exact label or row.',
        },
        'do': {
          'type': 'string',
          'enum': [
            'press',
            'double_press',
            'right_press',
            'set',
            'increase',
            'decrease',
            'scroll_down',
            'scroll_up',
          ],
          'description': 'set if there is a value, otherwise press.',
        },
        'value': {'type': 'string', 'description': 'What to put in a field.'},
        'enter': {
          'type': 'boolean',
          'description':
              'Press Enter after setting the value. Fields in panels take a '
              'value only then.',
        },
      },
      required: ['control'],
    ),
    _tool(
      'use_pointer',
      'Click or drag in the window',
      'Clicks, drags, rests or turns the wheel at a point of the window, '
          'measured in pixels of get_picture with of "window", from the top '
          'left. For what has no command and no control: picking an edge or '
          'face of a part, sketching, dragging a grip. $_pointerWarning',
      _usePointer,
      inputs: {
        'at': _point,
        'to': {..._point, 'description': 'Drag to here.'},
        'button': {
          'type': 'string',
          'enum': [...AgentScreen.buttons.keys, 'none'],
          'description': 'left if left out; none only rests the pointer there.',
        },
        'count': {
          'type': 'integer',
          'minimum': 1,
          'maximum': 3,
          'description': '2 for a double click.',
        },
        'keys': {
          'type': 'array',
          'items': {
            'type': 'string',
            'enum': [...AgentScreen.modifiers.keys],
          },
          'description': 'Held down meanwhile.',
        },
        'wheel': {
          'type': 'number',
          'description':
              'Turn the wheel by this many pixels instead of clicking, down '
              'if positive.',
        },
      },
      required: ['at'],
    ),
    _tool(
      'press_key',
      'Press a key',
      'Presses a key, or several together: "escape", "enter", "tab", '
          '"delete", "f3", "ctrl+z" ("cmd+z" on a Mac).',
      _pressKey,
      inputs: {
        'key': {'type': 'string'},
      },
      required: ['key'],
    ),
    _tool(
      'choose_file',
      'Choose a file',
      'Answers with full paths when the app wants a file or folder '
          '(wants_file), in place of the file dialog: after the commands '
          '_open, _save, _saveDxf, an export or a button that needs one. No '
          'paths cancels. When a file would be replaced the person is asked.',
      _chooseFile,
      inputs: {
        'paths': {
          'type': 'array',
          'items': {'type': 'string'},
        },
      },
      required: ['paths'],
    ),
    _tool(
      'get_part',
      'Read a 3D part',
      'A sheet metal part or solid of the drawing: its steps in order with '
          'their sizes, formulas and problems, and its named sizes. Works on '
          'solids made in nanoCAD too, when they have the shape of a sheet '
          'metal part. Without part it lists the parts of the drawing.',
      _getPart,
      readOnly: true,
      inputs: {
        'part': _whichPart,
        'design': {
          'type': 'boolean',
          'description':
              'Also give the whole design as it is stored, for change_part. '
              'Angles in it are in radians.',
        },
      },
    ),
    _tool(
      'change_part',
      'Change or make a 3D part',
      'Changes sizes of a part, wherever the drawing shows it, with the '
          'views and assemblies made from it. All that is asked for is one '
          'step to undo, and nothing changes when a step would no longer '
          'fit. With design it is made anew from that; without part this is '
          'a new part. Read a part with design first for how that looks. '
          'A chamfer has a distance, and can be given a secondDistance or '
          'an angle to the first face as well, one of the two. '
          'Most parts are easier to start with commands, such as EXTRUDE and '
          'those that start with SM.',
      _changePart,
      inputs: {
        'part': _whichPart,
        'sizes': {
          'type': 'array',
          'items': {
            'type': 'object',
            'properties': {
              'step': {'type': 'string'},
              'size': {'type': 'string'},
              'value': {
                'type': ['number', 'string'],
                'description': 'A number, or a formula such as "width / 2".',
              },
            },
            'required': ['step', 'size', 'value'],
          },
        },
        'named_sizes': {
          'type': 'object',
          'description':
              'Named sizes to set, each to a number or formula, or to null '
              'to take it away. They are set before sizes.',
        },
        'name': {'type': 'string'},
        'material': {
          'type': 'string',
          'description':
              'A usual one, such as "Stainless steel", brings its density, '
              'colour and finish.',
        },
        'finish': {
          'type': 'string',
          'enum': [for (final f in CadFinish.values) f.name],
          'description': 'How the surface shines in the realistic style.',
        },
        'density': {'type': 'number', 'description': 'In g/cm³.'},
        'design': {'type': 'object'},
        'kind': {
          'type': 'string',
          'enum': [PartSource.sheetMetalKind, PartSource.solidsKind],
          'description': 'Of a new part.',
        },
        'at': {
          'type': 'array',
          'items': {'type': 'number'},
          'minItems': 2,
          'maxItems': 3,
          'description': 'Where the origin of a new part goes.',
        },
      },
    ),
  ];

  static const _whichPart = {
    'type': ['integer', 'string'],
    'description': 'The id of an object that shows it, or its part id or name.',
  };

  static const _point = {
    'type': 'array',
    'items': {'type': 'number'},
    'minItems': 2,
    'maxItems': 2,
  };

  AgentTool _tool(
    String name,
    String title,
    String description,
    Future<AgentAnswer> Function(Map<String, dynamic> inputs) run, {
    Map<String, Object?> inputs = const {},
    List<String> required = const [],
    bool readOnly = false,
  }) => AgentTool(
    name: name,
    title: title,
    description: description,
    inputs: {
      ...inputs,
      if (name != 'list_windows')
        'window': {
          'type': 'integer',
          'description': 'Id from list_windows, for this call only.',
        },
    },
    required: required,
    readOnly: readOnly,
    call: (given) {
      if (!readOnly) {
        final what = '$given';
        DevTools.instance.add(
          'Agent: $name '
          '${what.length > 200 ? '${what.substring(0, 200)}…' : what}',
        );
      }
      Future<AgentAnswer> answer() async {
        try {
          if (!given.containsKey('window')) return await run(given);
          final id = given['window'];
          if (id is! int) throw _closed;
          final w = _access.windows
              .where((w) => _access.idOf(w) == id)
              .firstOrNull;
          if (w == null) throw _closed;
          final result = await _access.inWindow(w, () => run(given));
          if (!_access.windows.contains(w)) throw _closed;
          return result;
        } on AgentRefusal catch (e) {
          return AgentAnswer.error(e.message);
        } catch (e) {
          return AgentAnswer.error('$name failed: $e');
        }
      }

      final done = _last.then(
        (_) => readOnly ? answer() : _access.asAgent(answer),
      );
      _last = done.then((_) {});
      return done;
    },
  );

  void _checkQuestion() {
    if (_access.question case final q?) {
      throw AgentRefusal(
        'The person has something to answer first, which only they can do in '
        'DartCAD: $q',
      );
    }
    if (AgentFiles.wanted != null) {
      throw const AgentRefusal(
        'A file is wanted first. Give it with choose_file, or no paths to '
        'cancel.',
      );
    }
  }

  static const _closed = AgentRefusal(
    'That window is closed or unknown. Choose an open id with list_windows.',
  );

  AgentWindow? get _chosen {
    final w = _access.target;
    if (w == null) return _access.window;
    if (!_access.windows.contains(w)) throw _closed;
    return w;
  }

  // Keystrokes go to the global focus, unlike a pointer or semantics action.
  void _checkFocus() {
    if (_access.target == null) return;
    final at = FocusManager.instance.primaryFocus?.context;
    if (at == null ||
        !at.mounted ||
        View.maybeOf(at) != View.of(_window.context)) {
      throw const AgentRefusal(
        'Focus that window first, then try the key or field again.',
      );
    }
  }

  AgentWindow get _window =>
      _chosen ?? (throw const AgentRefusal('No window is open.'));

  CadViewController get _drawing {
    final c = _window.shownTab?.controller;
    if (c == null) {
      throw const AgentRefusal(
        'No drawing is on screen. Start one with run_command "_new".',
      );
    }
    _objects.watch(c.session);
    return c;
  }

  /// Lets what was begun get on screen, and waits a while for files.
  Future<void> _settle() async {
    for (var i = 0; i < 2; i++) {
      await _frame();
    }
    final until = DateTime.now().add(const Duration(seconds: 20));
    while (_access.question == null &&
        AgentFiles.wanted == null &&
        (_chosen?.isBusy ?? false) &&
        DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await _frame();
    }
  }

  static Future<void> _frame() async {
    final binding = WidgetsBinding.instance;
    // Behind other windows nothing asks for frames.
    if (!binding.framesEnabled) binding.scheduleWarmUpFrame();
    await binding.endOfFrame.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
  }

  /// What the agent has to know besides what it asked for.
  Map<String, Object?> get _besides {
    final w = _chosen;
    final open =
        w != null && w.mounted && !(ModalRoute.isCurrentOf(w.context) ?? true);
    return {
      if (AgentFiles.wanted case final f?)
        'wants_file': {...f.toJson(), 'answer_with': 'choose_file'},
      if (_access.question case final q?)
        'waiting_for_the_person':
            '$q Only the person can answer, in DartCAD. Tell them, and look '
            'again later with get_state.'
      else if (open)
        'open_over_the_drawing':
            'A dialog or page is open. See what is on it with list_controls.',
      'problem': ?w?.shownTab?.error,
      if (w != null && w.mounted)
        if (NoticeScope.maybeOf(w.context)?.notices case final shown?
            when shown.isNotEmpty)
          'notices': [for (final n in shown) n.text],
    };
  }

  // ---- The tools

  Future<AgentAnswer> _getState(Map<String, dynamic> _) async {
    final w = _window;
    final tab = w.shownTab, c = tab?.controller;
    return AgentAnswer({
      'window': _access.idOf(w),
      'tabs': [
        for (final (i, t) in w.openTabs.indexed)
          {
            'number': i + 1,
            'title': t.title,
            'path': ?t.path,
            if (t == tab) 'on_screen': true,
            if (t.isDirty) 'unsaved_changes': true,
            if (t.pdf != null) 'is_pdf': true,
          },
      ],
      if (c != null) ...{
        'drawing': _describe(c),
        'view_3d': ?describeScene(tab!),
        ..._running(c),
        'command_line': [
          for (final line in c.history.skip(
            c.history.length > 10 ? c.history.length - 10 : 0,
          ))
            line,
        ],
      },
      ..._besides,
    });
  }

  Future<AgentAnswer> _getDevTools(Map<String, dynamic> inputs) async {
    final w = _window, tools = DevTools.instance;
    final found = tools.find(
      inputs['find'] as String? ?? '',
      errorsOnly: inputs['errors_only'] == true,
    );
    final most = (inputs['lines'] as num?)?.toInt() ?? 100;
    return AgentAnswer({
      for (final MapEntry(key: heading, value: facts)
          in tools.facts(w.context, w.shownTab).entries)
        heading: {for (final f in facts) f.label: f.value},
      'log_lines_found': found.length,
      'log': [
        for (final l in found.skip(math.max(0, found.length - most))) '$l',
      ],
      ..._besides,
    });
  }

  Map<String, Object?> _describe(CadViewController c) {
    final d = c.drawing;
    _objects.watch(c.session);
    final b = c.displayList.bounds;
    return {
      'format': d.format.name,
      'units': d.units.name,
      'space': '${c.space}',
      'spaces': [for (final s in c.spaces) '$s'],
      'objects': c.entities.length,
      if (!b.isEmpty) 'bounds': [b.minX, b.minY, b.maxX, b.maxY],
      'current_layer': c.currentLayer,
      'layers': [
        for (final name in {
          ...c.listedLayers,
          ...d.layers.keys,
          c.currentLayer,
        })
          _layerDetails(c, name),
      ],
      'text_styles': d.textStyles.keys.toList(),
      'dimension_styles': d.dimStyles.keys.toList(),
      'linetypes': {'Continuous', ...d.linetypes.keys}.toList(),
      'blocks': [
        for (final b in d.blocks.values)
          if (!b.isAnonymous && !b.isXref && !b.fromXref) b.name,
      ],
      if (ownXrefs(d) case final links when links.isNotEmpty)
        'references': [
          for (final b in links)
            {
              'name': b.name,
              'file': b.xrefPath,
              if (c.xrefs?.contentsOf(b) == null) 'not_loaded': true,
            },
        ],
      'selected': [for (final e in c.selection.take(200)) _objects.of(e)],
      if (c.selection.length > 200) 'selected_count': c.selection.length,
      'undo': ?c.undoLabel,
      if (!c.editable) 'read_only': true,
    };
  }

  /// The command that is running, and what it waits for.
  Map<String, Object?> _running(CadViewController c) {
    final cmd = c.command, name = c.commandName, options = c.commandOptions;
    return {
      'selection': [for (final e in c.selection.take(20)) _objects.of(e)],
      'selection_count': c.selection.length,
      if (name != null)
        'running': {
          if (cmd?.selecting ?? false)
            'finish': _finishSelection
          else if (name == 'TEXT' &&
              c.commandPrompt == c.strings.promptEnterText)
            'finish': 'Type another line or send "" (Enter) to finish TEXT.',
          'command': name,
          'wants': c.commandPrompt,
          if (options.isNotEmpty) 'options': options,
          if (cmd?.selecting ?? false) 'selected': c.selection.length,
          'found': ?cmd?.result,
        },
    };
  }

  Future<AgentAnswer> _listCommands(Map<String, dynamic> inputs) async {
    final w = _window;
    final find = '${inputs['find'] ?? ''}'.trim().toLowerCase();
    final words = find.split(RegExp(r'\s+'));
    final found = [
      for (final c in commandsOf(w))
        if (find.isEmpty ||
            words.every(
              '${c['command']} ${c['short'] ?? ''} ${c['name']} '
                      '${c['does'] ?? ''}'
                  .toLowerCase()
                  .contains,
            ))
          c,
    ];
    return AgentAnswer({'commands': found, 'count': found.length});
  }

  /// All the commands there are in [w]: the tools of the ribbon, the rest of
  /// what the command line knows, and what else the window does.
  static List<Map<String, Object?>> commandsOf(AgentWindow w) {
    final context = w.context;
    final c = w.shownTab?.controller;
    final actions = w.toolActions;
    final strings = cadL10n(context);
    final listed = <String>{};
    final out = <Map<String, Object?>>[];
    void add(String command, String short, String name, String? does) {
      if (!listed.add(command)) return;
      if (short.isNotEmpty) listed.add(short);
      final action = actions[command];
      out.add({
        'command': command,
        if (short.isNotEmpty) 'short': short,
        'name': name,
        'does': agentHelp(command) ?? does ?? name,
        if (c == null ? action == null : !(action?.enabled ?? true))
          'usable_now': false,
        if (action?.on ?? false) 'on': true,
      });
    }

    for (final t in tools.values) {
      add(t.command, t.alias, t.labelIn(context), t.helpIn(context));
    }
    for (final (command, short, _) in commandHelp) {
      final does = commandDescription(command, strings);
      add(command, short, does, null);
    }
    for (final command in c?.hostCommands.keys ?? const <String>[]) {
      add(command, '', command, null);
    }
    return out;
  }

  Future<AgentAnswer> _runCommand(Map<String, dynamic> inputs) async {
    final w = _window;
    final name = '${inputs['command'] ?? ''}'.trim();
    if (inputs.containsKey('geometry')) {
      return _useGeometry(name.toUpperCase(), inputs);
    }
    final answers = [
      for (final i in inputs['inputs'] as List? ?? const []) '$i',
    ];
    _checkQuestion();
    if (!(ModalRoute.isCurrentOf(w.context) ?? true)) {
      throw const AgentRefusal(
        'A dialog or page is open over the drawing. Finish or close it first, '
        'with list_controls and use_control.',
      );
    }
    // Kept, as the command can open another drawing.
    final before = w.shownTab?.controller;
    if (before != null) _objects.watch(before.session);
    final space = before?.space;
    final was = before == null ? null : _objects.index(before.entities);
    // ERASE can act on a preselection before the first prompt. Validate
    // the leading object ids together, leaving later text answers alone.
    if (name.isNotEmpty &&
        was != null &&
        answers.isNotEmpty &&
        _objectInput.hasMatch(answers.first.trim()) &&
        !(commandFor(name, before!)?.acceptsText ?? false)) {
      for (final answer in answers) {
        final match = _objectInput.firstMatch(answer.trim());
        if (match == null) break;
        final id = int.tryParse(match[1]!);
        if (id != null && id < 0) throw const AgentRefusal(_readOnlyId);
        if (!was.containsKey(id)) {
          throw AgentRefusal(
            'There is no object $answer here. Check list_objects.',
          );
        }
      }
    }
    w.shownTab?.error = null;
    final said = [...?before?.history];

    String? problem;
    if (name.isNotEmpty) {
      problem = _begin(w, before, name);
    } else if (before == null || !_waits(before)) {
      problem = 'No command is running. Give one.';
    }
    var used = 0;
    if (problem == null) {
      // Starting some commands takes a frame, such as turning the drawing.
      await _settle();
      for (final a in answers) {
        final c = w.shownTab?.controller;
        if (c == null || c != before || !_waits(c)) {
          problem =
              immediateSolid(name) ?? 'The command ended before this input.';
          break;
        }
        problem = _give(c, a);
        if (problem != null) break;
        used++;
      }
      await _settle();
    }

    final c = w.shownTab?.controller;
    return AgentAnswer({
      if (problem != null) ...{
        'error': problem,
        if (used < answers.length) 'at_input': used + 1,
      },
      if (c != null) ..._running(c),
      if (c != null && c == before && !_waits(c)) 'finished': true,
      if (before != null) 'said': _newLines(said, before.history),
      if (c != null && c != before) 'now_on_screen': w.shownTab!.title,
      if (c != null && c == before)
        if (c.space != space) 'space': '${c.space}' else ..._changes(c, was!),
      ..._besides,
    }, isError: problem != null);
  }

  /// Whether [c] waits for an answer on the command line.
  static bool _waits(CadViewController c) =>
      c.command != null ||
      c.placingSelection ||
      c.tool == CadTool.zoomWindow ||
      c.tool == CadTool.measure;

  /// Starts the command [name]. Returns what went wrong.
  static String? _begin(AgentWindow w, CadViewController? c, String name) {
    final typed = name.toUpperCase();
    final command =
        tools.keys.where((k) => k == name).firstOrNull ??
        tools.values
            .where((t) => t.command.toUpperCase() == typed || t.alias == typed)
            .firstOrNull
            ?.command ??
        typed;
    if (w.toolActions[command] case final action?) {
      if (!action.enabled) return '$command can\'t be used now.';
      action.run();
      return null;
    }
    if (c == null) return 'Open or start a drawing first ("_new").';
    if (!c.runCommand(command)) {
      return c.editable
          ? 'There is no command $name. Look for it with list_commands.'
          : 'This drawing can only be looked at.';
    }
    return null;
  }

  static final _objectInput = RegExp(r'^#(-?\d+)$');
  static const _finishSelection =
      'Send "" (Enter) to finish selecting before the next value.';

  /// Gives the running command one answer. Returns what went wrong.
  String? _give(CadViewController c, String answer) {
    final object = _objectInput.firstMatch(answer.trim());
    if (object == null || (c.command?.acceptsText ?? false)) {
      return c.commandInput(answer)
          ? null
          : '"$answer" isn\'t what the command wants: ${c.commandPrompt} '
                '${c.command?.selecting == true ? _finishSelection : ""}';
    }
    final id = int.tryParse(object[1]!);
    if (id == null) return 'Give an object id from list_objects.';
    final e = _objects.index(c.entities)[id];
    if (id < 0) return _readOnlyId;
    if (e == null) return 'There is no object $id here.';
    final cmd = c.command;
    if (cmd == null || cmd.selecting) {
      if (!c.isSelectable(e) || !(cmd?.canPick(e) ?? true)) {
        return 'Object $id can\'t be selected for this.';
      }
      c.select([e], add: true);
      return null;
    }
    if (!cmd.picksObjects) {
      final why = c.selection.isEmpty
          ? ''
          : 'Objects are already selected. Give the next value, or cancel and clear with select_objects ids []. ';
      return '${why}The command wants ${c.commandPrompt}';
    }
    final path = pathOf(e);
    final at = path?.at(path.length / 2);
    if (at == null || c.entityAt(Offset(at.x, at.y)) != e) {
      return 'Give a point on object $id instead of its id.';
    }
    return c.commandInput('${at.x},${at.y}') ? null : 'Object $id won\'t do.';
  }

  /// The lines of [now] that weren't there in [before]. The history drops
  /// its oldest lines when it is full.
  static List<String> _newLines(List<String> before, List<String> now) {
    for (var gone = 0; gone <= before.length; gone++) {
      final kept = before.length - gone;
      if (kept > now.length) continue;
      var same = true;
      for (var i = 0; i < kept && same; i++) {
        same = identical(before[gone + i], now[i]);
      }
      if (same) return now.sublist(kept);
    }
    return now;
  }

  static const _mostChanges = 50;

  Map<String, Object?> _changes(CadViewController c, Map<int, CadEntity> was) {
    final heights = AgentHeights();
    final now = _objects.index(c.entities);
    final added = [
      for (final MapEntry(:key, :value) in now.entries)
        if (!was.containsKey(key)) (key, value),
    ];
    final changed = [
      for (final MapEntry(:key, :value) in now.entries)
        if (was[key] case final old? when !identical(old, value)) (key, value),
    ];
    final removed = [
      for (final id in was.keys)
        if (!now.containsKey(id)) id,
    ];
    return {
      for (final (what, list) in [('added', added), ('changed', changed)])
        if (list.isNotEmpty) ...{
          what: [
            for (final (id, e) in list.take(_mostChanges))
              describeObject(
                e,
                id: id,
                drawing: c.drawing,
                heights: heights,
                bounds: c.pickIndex.boundsOf(e),
              ),
          ],
          if (list.length > _mostChanges) '${what}_count': list.length,
        },
      if (removed.isNotEmpty) 'removed': removed.take(500).toList(),
      if (removed.length > 500) 'removed_count': removed.length,
    };
  }

  Future<AgentAnswer> _cancelCommand(Map<String, dynamic> _) async {
    final c = _drawing;
    final name = c.command?.name;
    c.cancel();
    await _settle();
    return AgentAnswer({'cancelled': name, ..._running(c), ..._besides});
  }

  Future<AgentAnswer> _listObjects(Map<String, dynamic> inputs) async {
    final c = _drawing;
    final block = inputs['block'] as String?,
        space = inputs['space'] as String?;
    final d = c.drawing;
    final here = c.activeViewport == null ? c.space : const CadModelSpace();
    CadSpace where = here;
    if (block != null) {
      if (space != null) {
        throw const AgentRefusal('Give block or space, not both.');
      }
      final b = d.block(block);
      if (b == null) {
        throw const AgentRefusal(
          'Unknown block. Check get_state for block names.',
        );
      }
      where = CadBlockSpace(b.name);
    } else if (space != null) {
      where =
          c.spaces
              .where((s) => s.toString().toUpperCase() == space.toUpperCase())
              .firstOrNull ??
          (throw AgentRefusal('Choose a space from ${c.spaces.join(", ")}.'));
    }
    final away = where != here;
    final entities = switch (where) {
      CadModelSpace() => d.modelSpace,
      CadLayoutSpace(:final layout) => c.session.entitiesOf(layout),
      CadBlockSpace(:final name) => d.block(name)!.entities,
    };
    final ids = inputs.containsKey('ids') ? _objectIds(inputs['ids']) : null;
    final only = ids?.toSet();
    final kind = inputs['kind'] as String?, layer = inputs['layer'] as String?;
    final text = (inputs['text'] as String?)?.toLowerCase();
    final selected = inputs['selected'] == true
        ? (Set<CadEntity>.identity()..addAll(c.selection))
        : null;
    final found = [
      for (final MapEntry(key: id, value: e)
          in _objects.index(entities).entries)
        if ((only?.contains(away ? -id : id) ?? true) &&
            (kind == null || kindOf(e) == kind.toLowerCase()) &&
            (layer == null ||
                e.props.layer.toUpperCase() == layer.toUpperCase()) &&
            (selected?.contains(e) ?? true) &&
            (text == null || _textOf(e).toLowerCase().contains(text)))
          (away ? -id : id, e),
    ];
    final heights = AgentHeights();
    final offset = (inputs['offset'] as num? ?? 0).toInt();
    final limit = (inputs['limit'] as num? ?? 100).toInt().clamp(1, 500);
    return AgentAnswer({
      'space': space == null && block == null ? '${c.space}' : '$where',
      'coordinates': where is CadBlockSpace
          ? 'block, before insertion'
          : where is CadLayoutSpace
          ? 'paper'
          : 'model',
      if (away) 'read_only': true,
      'units': c.drawing.units.name,
      'count': found.length,
      'objects': [
        for (final (id, e) in found.skip(offset < 0 ? 0 : offset).take(limit))
          describeObject(
            e,
            id: id,
            drawing: c.drawing,
            heights: heights,
            bounds: away
                ? CadDisplayListBuilder(d).buildEntities([e]).bounds
                : c.pickIndex.boundsOf(e),
          ),
      ],
      if (offset + limit < found.length) 'next_offset': offset + limit,
    });
  }

  static String _textOf(CadEntity e) => switch (e) {
    CadText(:final text) ||
    CadMText(:final text) ||
    CadTolerance(:final text) ||
    CadDimension(:final text) => text,
    CadInsert(:final block, :final attributes) => [
      block,
      for (final a in attributes) a.text,
    ].join('\n'),
    CadLeader(note: CadMText(:final text)) => text,
    _ => '',
  };

  // Some clients encode an integer id as 1.0. Never truncate a fraction
  // to the id of a different object.
  static Iterable<int> _objectIds(Object? ids) sync* {
    if (ids is! List) throw const AgentRefusal('Give ids as an array.');
    for (final n in ids) {
      if (n is! num || !n.isFinite || n != n.toInt()) {
        throw const AgentRefusal('Use integer ids from list_objects.');
      }
      yield n.toInt();
    }
  }

  static const _readOnlyId =
      'This id is read-only. Open its block or space and run list_objects again.';

  Future<AgentAnswer> _selectObjects(Map<String, dynamic> inputs) async {
    final c = _drawing;
    final here = _objects.index(c.entities);
    final chosen = <CadEntity>[];
    for (final n in _objectIds(inputs['ids'])) {
      if (n < 0) throw const AgentRefusal(_readOnlyId);
      final e = here[n];
      if (e == null) throw AgentRefusal('There is no object $n here.');
      if (!c.isSelectable(e)) {
        throw AgentRefusal(
          'Object $n can\'t be selected: its layer is hidden or locked.',
        );
      }
      chosen.add(e);
    }
    c.select(chosen, add: inputs['add'] == true);
    await _settle();
    return AgentAnswer({
      'selected': [for (final e in c.selection.take(500)) _objects.of(e)],
      'count': c.selection.length,
      ..._running(c),
    });
  }

  /// No side of a picture is longer. Larger ones are made smaller by those
  /// who look at them.
  static const _longestSide = 1568.0;

  Future<AgentAnswer> _getPicture(Map<String, dynamic> inputs) async {
    final w = _window;
    final ui.Image image;
    if (inputs.keys.any({'box', 'direction', 'z_range'}.contains)) {
      final area = await _areaPicture(
        _drawing,
        w.shownTab?.scene,
        inputs,
        _pictures,
      );
      if (inputs['of'] == 'window') {
        try {
          image = await _windowPicture(w, area);
        } finally {
          area.dispose();
        }
      } else {
        image = area;
      }
    } else {
      await _settle();
      final boundary = _boundary(w, window: inputs['of'] == 'window');
      if (boundary == null || !boundary.hasSize || boundary.size.isEmpty) {
        throw const AgentRefusal('There is nothing to take a picture of.');
      }
      image = await boundary.toImage(pixelRatio: _pictureScale(boundary.size));
    }
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return AgentAnswer({
        'width': image.width,
        'height': image.height,
        if (inputs['of'] == 'window' && inputs.containsKey('box'))
          'warning': _pointerWarning,
        ..._besides,
      }, picture: png!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  }

  static double _pictureScale(Size size) =>
      (_longestSide / size.longestSide).clamp(0.1, 2.0);

  static RenderRepaintBoundary? _boundary(
    AgentWindow w, {
    required bool window,
  }) => !w.mounted
      ? null
      : window
      ? Navigator.of(
          w.context,
          rootNavigator: true,
        ).context.findAncestorRenderObjectOfType<RenderRepaintBoundary>()
      : w.drawingBoundary;

  Future<AgentAnswer> _showDrawing(Map<String, dynamic> inputs) async {
    final w = _window;
    if (inputs['tab'] case final num n) {
      final open = w.openTabs;
      if (n < 1 || n > open.length) {
        throw AgentRefusal('There is no tab $n. There are ${open.length}.');
      }
      w.showTab(open[n.toInt() - 1]);
      await _settle();
    }
    if (inputs['space'] case final String name) {
      final c = _drawing;
      final to = c.spaces
          .where((s) => '$s'.toUpperCase() == name.toUpperCase())
          .firstOrNull;
      if (to == null) {
        throw AgentRefusal('Spaces here: ${c.spaces.join(', ')}.');
      }
      c.space = to;
      await _settle();
    }
    return _getState(const {});
  }

  // ---- 3D parts

  /// The part that [which] names, and the solid it was recognized in.
  (PartSource, RecognizedPart?) _part(CadViewController c, Object which) {
    final d = c.drawing;
    if (which is num) {
      if (which < 0) throw const AgentRefusal(_readOnlyId);
      final id = _objectIds([which]).single;
      final e = _objects.index(c.entities)[id];
      if (e == null) throw AgentRefusal('There is no object $which here.');
      if (partIn(d, [e]) case final part?) return (part, null);
      try {
        if (recognizePart(d, [e]) case final found?) {
          return (found.part, found);
        }
      } on SheetMetalException catch (e) {
        throw AgentRefusal('Object $which is no part: ${e.message}');
      }
      throw AgentRefusal('Object $which is no part.');
    }
    final name = '$which'.toUpperCase();
    final named = [
      for (final (block, part) in partsOf(d))
        if (part.id == which ||
            part.name.toUpperCase() == name ||
            block.name.toUpperCase() == name)
          part,
    ];
    return switch (named) {
      [final part] => (part, null),
      [] => throw AgentRefusal(
        'There is no part "$which". List them with get_part.',
      ),
      _ => throw AgentRefusal(
        'There are ${named.length} parts called "$which". Give one of these '
        'part ids: ${named.map((p) => p.id).join(', ')}.',
      ),
    };
  }

  Future<AgentAnswer> _getPart(Map<String, dynamic> inputs) async {
    final c = _drawing;
    final which = inputs['part'];
    try {
      if (which != null) {
        final (part, recognized) = _part(c, which as Object);
        return AgentAnswer({
          ...describePart(part, design: inputs['design'] == true),
          if (recognized != null) 'made_in_another_program': true,
        });
      }
    } on PartRefusal catch (e) {
      throw AgentRefusal(e.message);
    }
    final here = _objects.index(c.entities);
    return AgentAnswer({
      'parts': [
        for (final (block, part) in partsOf(c.drawing))
          if (block.fromXref || partWithId(c.drawing, part.id) != null)
            {
              'part': part.id,
              'kind': part.kind,
              'name': part.name.isEmpty ? block.name : part.name,
              // Its file has to be opened to change it.
              if (block.fromXref) 'in_reference': block.name.split('|').first,
              'objects': [
                for (final MapEntry(:key, :value) in here.entries)
                  if (value is CadInsert &&
                      value.block.toUpperCase() == block.name.toUpperCase())
                    key,
              ],
            },
      ],
    });
  }

  Future<AgentAnswer> _changePart(Map<String, dynamic> inputs) async {
    _checkQuestion();
    final w = _window, c = _drawing;
    if (!c.editable) {
      throw const AgentRefusal('This drawing can only be looked at.');
    }
    if (!keepsParts(c.drawing)) {
      throw const AgentRefusal(
        'A DGN drawing can\'t keep parts. Save it as DXF first.',
      );
    }
    final which = inputs['part'];
    final design = inputs['design'] as Map<String, dynamic>?;
    if (which == null && design == null) {
      throw const AgentRefusal('Give a part, or a design for a new one.');
    }
    final was = _objects.index(c.entities);
    final String id;
    try {
      final (old, recognized) = which == null
          ? (null, null)
          : _part(c, which as Object);
      if (old != null && recognized == null) {
        final link = partsOf(c.drawing)
            .where((p) => p.$2.id == old.id)
            .map((p) => p.$1)
            .where((b) => b.fromXref)
            .firstOrNull;
        if (link != null && partWithId(c.drawing, old.id) == null) {
          throw AgentRefusal(
            'That part is in another file, shown here as the reference '
            '"${link.name.split('|').first}". Open that file to change it.',
          );
        }
      }
      var part = design == null
          ? old!
          : designPart(
              design,
              old: old,
              kind: inputs['kind'] as String? ?? PartSource.sheetMetalKind,
              units: c.drawing.units,
            );
      final named = inputs['named_sizes'] as Map<String, dynamic>? ?? const {};
      final sizes = inputs['sizes'] as List? ?? const [];
      if (named.isNotEmpty || sizes.isNotEmpty) {
        part = changeSizes(
          part,
          named: {
            for (final MapEntry(:key, :value) in named.entries)
              key: value == null ? null : '$value',
          },
          sizes: [
            for (final s in sizes.cast<Map<String, dynamic>>())
              (
                step: '${s['step']}',
                size: '${s['size']}',
                value: '${s['value']}',
              ),
          ],
        );
      }
      if (inputs['material'] case final String material) {
        part = madeOfNamed(part, material);
      }
      if (CadFinish.named(inputs['finish'] as String?) case final finish?) {
        part = finishedAs(part, finish);
      }
      part = part.copyWith(
        name: inputs['name'] as String?,
        density: (inputs['density'] as num?)?.toDouble(),
      );
      final label = appL10n(w.context).editPart;
      if (old == null) {
        final at = (inputs['at'] as List?)?.cast<num>();
        keepPart(
          c,
          part,
          label: label,
          at: at == null
              ? null
              : CadVec3(
                  at[0].toDouble(),
                  at[1].toDouble(),
                  at.length > 2 ? at[2].toDouble() : 0,
                ),
        );
      } else if (!putPart(c, part, label: label, recognized: recognized)) {
        throw const AgentRefusal('The drawing doesn\'t show that part.');
      }
      id = part.id;
    } on PartRefusal catch (e) {
      throw AgentRefusal('${e.message} Nothing was changed.');
    }
    await _settle();
    final now = partWithId(c.drawing, id);
    return AgentAnswer({
      if (now != null) ...describePart(now),
      ..._changes(c, was),
      ..._besides,
    });
  }

  // ---- What is on screen

  /// Lets menus and dialogs finish opening.
  Future<void> _settleScreen() async {
    await _settle();
    final until = DateTime.now().add(const Duration(milliseconds: 700));
    for (
      var i = 0;
      i < 60 &&
          WidgetsBinding.instance.hasScheduledFrame &&
          DateTime.now().isBefore(until);
      i++
    ) {
      await _frame();
    }
  }

  Future<List<AgentControl>> _controls() async {
    final w = _window;
    screen.open();
    await _settleScreen();
    return w.mounted ? screen.controls(w) : const [];
  }

  /// Boxes and points are in pixels of the window's picture.
  double get _windowScale => _pictureScale(AgentScreen.sizeOf(_window));

  static const _mostControls = 200;

  Future<AgentAnswer> _listControls(Map<String, dynamic> inputs) async {
    final find = (inputs['find'] as String? ?? '').toLowerCase();
    final found = [
      for (final c in await _controls())
        if ((inputs['texts'] != false || !c.isText) && c.has(find)) c,
    ];
    final offset = (inputs['offset'] as num? ?? 0).toInt();
    final scale = _windowScale;
    return AgentAnswer({
      'count': found.length,
      'controls': [
        for (final c in found.skip(offset < 0 ? 0 : offset).take(_mostControls))
          c.toJson(scale),
      ],
      if (offset + _mostControls < found.length)
        'next_offset': offset + _mostControls,
      ..._besides,
    });
  }

  AgentControl _control(List<AgentControl> here, Object? which) {
    final id = which is num ? which.toInt() : int.tryParse('$which');
    if (id != null) {
      final c = here.where((c) => c.id == id).firstOrNull;
      if (c != null) return c;
      if (which is num) {
        throw AgentRefusal(
          'Control $id isn\'t on screen now. Look again with list_controls.',
        );
      }
    }
    final label = '$which'.trim().toLowerCase();
    var named = [
      for (final c in here)
        if (c.label.toLowerCase() == label) c,
    ];
    if (named.isEmpty) {
      named = [
        for (final c in here)
          if (!c.isText && c.row?.toLowerCase() == label) c,
      ];
    }
    // The words beside a field are often the same as its label.
    if (named.any((c) => !c.isText)) {
      named = [
        for (final c in named)
          if (!c.isText) c,
      ];
    }
    return switch (named) {
      [final c] => c,
      [] => throw AgentRefusal(
        'There is no control "$which" on screen. See them with '
        'list_controls.',
      ),
      _ => throw AgentRefusal(
        'There are ${named.length} called "$which". Give one of these ids: '
        '${named.map((c) => c.id).join(', ')}.',
      ),
    };
  }

  Future<AgentAnswer> _useControl(Map<String, dynamic> inputs) async {
    _checkQuestion();
    var here = await _controls();
    var c = _control(here, inputs['control']);
    final value = inputs['value'] as String?;
    final what = inputs['do'] as String? ?? (value == null ? 'press' : 'set');
    if (!c.isEnabled) {
      throw AgentRefusal('"${c.label}" can\'t be used now.');
    }
    if (c.isHidden) {
      screen.act(c, SemanticsAction.showOnScreen);
      here = await _controls();
      c = _control(here, c.id);
    }
    return _changing(here, () async {
      switch (what) {
        case 'press' when c.can(SemanticsAction.tap):
          screen.act(c, SemanticsAction.tap);
        case 'press':
          await _pointAt(c.box.center, button: kPrimaryButton);
        case 'double_press':
          await _pointAt(c.box.center, button: kPrimaryButton, count: 2);
        case 'right_press':
          await _pointAt(c.box.center, button: kSecondaryButton);
        case 'set':
          if (value == null) throw const AgentRefusal('Give a value.');
          if (!c.isField) {
            throw AgentRefusal(
              '"${c.label}" is a ${c.kind}, not a field to fill in.',
            );
          }
          if (c.can(SemanticsAction.focus)) {
            screen.act(c, SemanticsAction.focus);
          }
          if (c.can(SemanticsAction.tap)) screen.act(c, SemanticsAction.tap);
          await _settle();
          _checkFocus();
          if (!AgentScreen.type(value)) {
            throw AgentRefusal('"${c.label}" can only be read.');
          }
          if (inputs['enter'] == true) {
            await _settle();
            _checkQuestion();
            _checkFocus();
            AgentScreen.press('enter');
          }
        case 'increase' || 'decrease':
          final action = what == 'increase'
              ? SemanticsAction.increase
              : SemanticsAction.decrease;
          if (!c.can(action)) {
            throw AgentRefusal('"${c.label}" can\'t be ${what}d.');
          }
          screen.act(c, action);
        case 'scroll_down' || 'scroll_up':
          AgentScreen.scroll(
            _window,
            c.box.center,
            Offset(0, what == 'scroll_down' ? 300 : -300),
          );
        default:
          throw AgentRefusal('$what isn\'t something to do.');
      }
    });
  }

  Future<void> _pointAt(
    Offset at, {
    Offset? to,
    int? button,
    int count = 1,
    Set<LogicalKeyboardKey> held = const {},
  }) => screen.point(
    _window,
    at,
    to: to,
    button: button,
    count: count,
    held: held,
    frame: _frame,
    // The next press mustn't answer what the last one had the person asked.
    ended: () => _access.question != null,
  );

  Future<AgentAnswer> _usePointer(Map<String, dynamic> inputs) async {
    _checkQuestion();
    final here = await _controls();
    final scale = _windowScale, size = AgentScreen.sizeOf(_window);
    Offset? point(String name) {
      if (inputs[name] case [final num x, final num y]) {
        final p = Offset(x / scale, y / scale);
        if (!(Offset.zero & size).contains(p)) {
          throw AgentRefusal('$name is outside the window.');
        }
        return p;
      }
      return null;
    }

    final at = point('at');
    if (at == null) throw const AgentRefusal('at is x, y.');
    final button = inputs['button'] as String? ?? 'left';
    return _changing(here, () async {
      if (inputs['wheel'] case final num by) {
        AgentScreen.scroll(_window, at, Offset(0, by.toDouble()));
        return;
      }
      if ((inputs['keys'] as List?)?.isNotEmpty ?? false) _checkFocus();
      await _pointAt(
        at,
        to: point('to'),
        button: AgentScreen.buttons[button],
        count: (inputs['count'] as num? ?? 1).toInt().clamp(1, 3),
        held: {
          for (final k in inputs['keys'] as List? ?? const [])
            ?AgentScreen.modifiers[k],
        },
      );
    });
  }

  /// What tells that a file was opened or saved, or that it wasn't.
  Object get _outcome {
    final w = _window;
    return (
      w.shownTab,
      w.shownTab?.error,
      w.isBusy,
      _access.question,
      AgentFiles.wanted,
      NoticeScope.maybeOf(w.context)?.notices,
      ModalRoute.isCurrentOf(w.context),
    );
  }

  Future<AgentAnswer> _chooseFile(Map<String, dynamic> inputs) async {
    final wanted = AgentFiles.wanted;
    if (wanted == null) {
      throw const AgentRefusal(
        'No file is wanted. Run the command first, such as _open.',
      );
    }
    if (inputs.containsKey('window') &&
        wanted.window != null &&
        wanted.window != inputs['window']) {
      throw const AgentRefusal(
        'Choose the file in the window that asked for it.',
      );
    }
    final paths = [for (final p in inputs['paths'] as List) '$p'];
    if (await wanted.problem(paths) case final problem?) {
      throw AgentRefusal(problem);
    }
    return _changing(await _controls(), () async {
      AgentFiles.choose(paths);
      final before = _outcome;
      if (paths.isEmpty) return;
      // Reading or writing takes a moment, and ends in something to see.
      final until = DateTime.now().add(const Duration(seconds: 2));
      while (_outcome == before && DateTime.now().isBefore(until)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await _frame();
      }
    }, choosing: true);
  }

  Future<AgentAnswer> _pressKey(Map<String, dynamic> inputs) async {
    _checkQuestion();
    final here = await _controls();
    return _changing(here, () async {
      _checkFocus();
      if (!AgentScreen.press('${inputs['key']}')) {
        throw AgentRefusal('There is no key ${inputs['key']}.');
      }
    });
  }

  /// Does [act], and tells what it changed on screen and in the drawing.
  Future<AgentAnswer> _changing(
    List<AgentControl> before,
    Future<void> Function() act, {
    bool choosing = false,
  }) async {
    final c = _window.shownTab?.controller;
    if (c != null) _objects.watch(c.session);
    final space = c?.space;
    final was = c == null ? null : _objects.index(c.entities);
    final said = [...?c?.history];
    final old = {for (final x in before) x.id: '${x.toJson(1)..remove('box')}'};

    // The person may have been asked something meanwhile.
    if (!choosing) _checkQuestion();
    await act();
    final now = await _controls();
    final shown = _chosen?.shownTab;
    final scale = _windowScale;
    final fresh = [
      for (final x in now)
        if (old[x.id] != '${x.toJson(1)..remove('box')}') x,
    ];
    final ids = {for (final x in now) x.id};
    final gone = old.keys.where((id) => !ids.contains(id)).length;
    return AgentAnswer({
      if (fresh.isNotEmpty)
        'new_on_screen': [
          for (final x in fresh.take(_mostControls ~/ 2)) x.toJson(scale),
        ],
      if (fresh.length > _mostControls ~/ 2) 'new_count': fresh.length,
      if (gone > 0) 'gone_from_screen': gone,
      if (fresh.isEmpty && gone == 0) 'screen': 'Nothing changed.',
      if (c != null && shown?.controller == c) ...{
        ..._running(c),
        if (_newLines(said, c.history) case final lines when lines.isNotEmpty)
          'said': lines,
        if (c.space != space) 'space': '${c.space}' else ..._changes(c, was!),
      } else if (shown != null && shown.controller != c)
        'now_on_screen': shown.title,
      ..._besides,
    });
  }
}
