part of 'agent_tools.dart';

const _appearance = {
  'color': {
    'type': ['integer', 'string'],
    'description':
        'ACI 1–255 or #RRGGBB. Objects also take ByLayer or ByBlock.',
  },
  'linetype': {
    'type': 'string',
    'description': 'Continuous or a drawing linetype. Objects also take ByLayer or ByBlock.',
  },
  'lineweight': {
    'type': 'integer',
    'description': 'Hundredths of a mm, -3 default, or for objects -1 ByLayer, -2 ByBlock.',
  },
};
const _flag = {'type': 'boolean'};
const _string = {'type': 'string'};
const _layerFields = {
  'name': _string,
  'create': _flag,
  'rename': _string,
  ..._appearance,
  'on': _flag,
  'frozen': _flag,
  'locked': _flag,
  'plot': _flag,
  'current': _flag,
  'opacity': {'type': 'integer', 'minimum': 0, 'maximum': 255},
};

/// Also check direct calls and nested properties, independently of the
/// transport's JSON schema validation.
class _Fields {
  _Fields(this.values);
  final Map<String, dynamic> values;
  T? get<T>(String key) {
    if (!values.containsKey(key)) return null;
    final value = values[key];
    if (value is! T) throw AgentRefusal('Give $key as a $T.');
    return value;
  }

  void check(Iterable<String> allowed) {
    for (final key in values.keys) {
      if (!allowed.contains(key)) {
        throw AgentRefusal(
          'Cannot set $key here. Choose from ${allowed.join(", ")}.',
        );
      }
    }
  }

  CadColor? color({bool object = false}) {
    if (!values.containsKey('color')) return null;
    final v = values['color'];
    if (v is int && v >= 1 && v <= 255) return CadIndexColor(v);
    if (v is String) {
      if (object && v.toLowerCase() == 'bylayer') return CadColor.byLayer;
      if (object && v.toLowerCase() == 'byblock') return CadColor.byBlock;
      if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) {
        return CadTrueColor(int.parse(v.substring(1), radix: 16));
      }
    }
    throw const AgentRefusal('Use color 1 to 255 or "#RRGGBB".');
  }

  int? weight({bool object = false}) {
    final w = get<int>('lineweight');
    if (w == null ||
        object && (w == -1 || w == -2) ||
        const {
          -3,
          0,
          5,
          9,
          13,
          15,
          18,
          20,
          25,
          30,
          35,
          40,
          50,
          53,
          60,
          70,
          80,
          90,
          100,
          106,
          120,
          140,
          158,
          200,
          211,
        }.contains(w)) {
      return w;
    }
    throw const AgentRefusal(
      'Choose a standard lineweight in hundredths of a mm, e.g. 25.',
    );
  }

  CadLinetypeRef? line(CadDrawing d, {bool object = false}) {
    final name = get<String>('linetype')?.toUpperCase();
    if (name == null) return null;
    if (object && name == 'BYLAYER') return CadLinetypeRef.byLayer;
    if (object && name == 'BYBLOCK') return CadLinetypeRef.byBlock;
    if (name != 'BYLAYER' && name != 'BYBLOCK') {
      for (final n in ['Continuous', ...d.linetypes.keys]) {
        if (n.toUpperCase() == name) return CadLinetypeRef.named(n);
      }
    }
    throw const AgentRefusal(
      'Choose Continuous or a linetype listed by get_state.',
    );
  }
}

Map<String, Object?> _layerDetails(CadViewController c, String name) {
  final l = c.drawing.layer(name) ?? CadLayer(name);
  return {
    'name': name,
    if (l.color != const CadIndexColor(7))
      'color': switch (l.color) {
        CadIndexColor(:final index) => index,
        CadTrueColor(:final rgb) => '#${rgb.toRadixString(16).padLeft(6, "0")}',
        _ => '${l.color}',
      },
    if (l.linetype.toUpperCase() != 'CONTINUOUS') 'linetype': l.linetype,
    if (l.lineweight != CadLineweight.byDefault) 'lineweight': l.lineweight,
    if (l.opacity != CadOpacity.opaque) 'opacity': l.opacity,
    if (name.toUpperCase() == c.currentLayer.toUpperCase()) 'current': true,
    if (!l.on) 'on': false,
    if (l.frozen) 'frozen': true,
    if (!l.plottable) 'plot': false,
    if (c.isLayerLocked(name)) 'locked': true,
    if (l.fromXref || name.contains('|')) 'reference': true,
    if (!c.isLayerVisible(name)) 'hidden': true,
  };
}

extension _LayerEdits on AgentTools {
  CadViewController get _editable {
    _checkQuestion();
    final c = _drawing;
    if (!c.editable) {
      throw const AgentRefusal('This drawing can only be looked at.');
    }
    if (AgentTools._waits(c) ||
        !(ModalRoute.isCurrentOf(_window.context) ?? true)) {
      throw const AgentRefusal(
        'Finish the command or close the dialog before editing.',
      );
    }
    return c;
  }

  Future<AgentAnswer> _changeLayer(Map<String, dynamic> inputs) async {
    final c = _editable, d = c.drawing;
    final f = _Fields(inputs)..check([..._layerFields.keys, 'window']);
    final name = f.get<String>('name')?.trim() ?? '';
    final create = f.get<bool>('create') ?? false;
    final rename = f.get<String>('rename')?.trim();
    final key = name.toUpperCase();
    bool taken(String n) =>
        n == '0' ||
        d.layer(n) != null ||
        c.session.layersInUse().contains(n.toUpperCase());
    if (create && rename != null) {
      throw const AgentRefusal('Give the new name with create alone.');
    }
    if (create || rename != null) {
      final to = rename ?? name;
      if (to.isEmpty ||
          to.length > 255 ||
          RegExp(r'[<>/\\":;?*|,=`\x00-\x1f]').hasMatch(to)) {
        throw const AgentRefusal(
          'Use a nonempty layer name of up to 255 characters without reserved punctuation.',
        );
      }
      if ((create || to.toUpperCase() != key) && taken(to)) {
        throw AgentRefusal('Layer "$to" is in use. Choose a free name.');
      }
    }
    if (!create && !taken(name)) {
      throw const AgentRefusal(
        'Unknown layer. Check get_state or give create true.',
      );
    }
    final was = d.layer(name) ?? CadLayer(name);
    if (rename != null && (!c.canRenameLayer(was.name) || was.fromXref)) {
      throw const AgentRefusal(
        'Layer 0 and reference layers cannot be renamed.',
      );
    }
    final current = f.get<bool>('current') ?? create;
    final already = c.currentLayer.toUpperCase() == key;
    if (!current && already && inputs.containsKey('current')) {
      throw const AgentRefusal('Make another layer current instead.');
    }
    final on = f.get<bool>('on');
    final frozen = f.get<bool>('frozen') ?? (on == true ? false : was.frozen);
    if (frozen && (current || already)) {
      throw const AgentRefusal(
        'Thaw the layer or make another layer current first.',
      );
    }
    final opacity = f.get<int>('opacity') ?? was.opacity;
    if (opacity < 0 || opacity > 255) {
      throw const AgentRefusal('Give opacity from 0 to 255.');
    }
    final editsDefinition = inputs.keys.any(
      (k) => !const {'window', 'name', 'create', 'current'}.contains(k),
    );
    if (!create && !editsDefinition && !current) {
      throw const AgentRefusal('Give a property to change or current true.');
    }
    final next = CadLayer(
      rename ?? was.name,
      color: f.color() ?? was.color,
      linetype: f.line(d)?.name ?? was.linetype,
      lineweight: f.weight() ?? was.lineweight,
      opacity: opacity,
      on: on ?? was.on,
      locked: f.get<bool>('locked') ?? was.locked,
      frozen: frozen,
      plottable: f.get<bool>('plot') ?? was.plottable,
      fromXref: was.fromXref && !editsDefinition,
    );
    c.defineLayer(
      next,
      from: was.name,
      current: current,
      label: create
          ? c.strings.newLayer
          : rename != null
          ? c.strings.undoRenameLayer
          : c.strings.undoProperties,
    );
    return AgentAnswer({
      'layer': _layerDetails(c, next.name),
      'current_layer': c.currentLayer,
    });
  }
}
