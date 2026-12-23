part of 'cad_commands.dart';

enum _LightAsk { place, side, up, brightness }

/// Says where the light in the 3D view comes from: it follows the pointer, as
/// if that were on a ball in the middle of the view, or is typed as angles.
/// It is a way of looking and changes nothing in the drawing.
class LightCommand extends CadCommand {
  LightCommand(super.c, {CadLens? lens}) : _given = lens;

  /// The view to light while it has no picture yet.
  final CadLens? _given;
  CadLens? get _lens => c.lens ?? _given;

  /// As it was, to go back to.
  CadLight _before = CadLight.usual;
  var _ask = _LightAsk.place;
  double _side = 0;

  @override
  String get name => 'LIGHT';

  @override
  void started() {
    if (_lens case final lens?) {
      _before = lens.light;
    } else {
      c.note(s.noteLightNoView);
      finish();
    }
  }

  CadLight get _now => _lens!.light;
  bool get _withModel => _lens?.light.withModel ?? false;

  static String _angle(double a) => '${a.round()}';

  @override
  String get prompt => switch (_ask) {
    _LightAsk.place => s.promptLight,
    _LightAsk.side =>
      _withModel
          ? s.promptLightPlan(_angle(_now.angles.$1))
          : s.promptLightSide(_angle(_now.angles.$1)),
    _LightAsk.up => s.promptLightUp(_angle(_now.angles.$2)),
    _LightAsk.brightness => s.promptLightBrightness(
      _angle(_now.brightness * 100),
    ),
  };

  @override
  List<String> get keywords => _ask != _LightAsk.place
      ? const []
      : [
          ...const ['Angle', 'Brightness'],
          _withModel ? 'Viewer' : 'Model',
          'Reset',
        ];

  @override
  bool get snaps => false;

  @override
  void moved(CadPointer p) {
    if (_ask == _LightAsk.place && p.screen != null) _follow(p.screen!);
  }

  /// Has the light come from where [at] is on a ball that fills the view.
  void _follow(Offset at) {
    final lens = _lens!, size = c.viewportSize;
    final r = math.max(1, size.shortestSide / 2);
    final x = (at.dx - size.width / 2) / r, y = (size.height / 2 - at.dy) / r;
    final z = math.sqrt(math.max(0, 1 - x * x - y * y));
    final to = CadVec3(x, y, z).normalized();
    lens.light = _now.copyWith(from: _withModel ? _inModel(to) : to);
  }

  /// [v] as the viewer has it, along the axes of the drawing.
  CadVec3 _inModel(CadVec3 v) {
    final e = _lens!.camera;
    return e.rightAxis * v.x + e.upAxis * v.y + e.backAxis * v.z;
  }

  @override
  void point(Offset p) {
    if (_ask != _LightAsk.place) return;
    _follow(_lens!.project(CadVec3(p.dx, p.dy, c.height)));
    finish();
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    final lens = _lens!, now = _now;
    switch (k) {
      case 'A':
        _ask = _LightAsk.side;
      case 'B':
        _ask = _LightAsk.brightness;
      case 'R':
        lens.light = CadLight.usual;
        finish();
      case 'M':
        lens.light = now.copyWith(from: _inModel(now.from), withModel: true);
      case _:
        final e = lens.camera, v = now.from;
        lens.light = now.copyWith(
          from: CadVec3(v.dot(e.rightAxis), v.dot(e.upAxis), v.dot(e.backAxis)),
          withModel: false,
        );
    }
    // Where the pointer is meanwhile isn't where the light should go.
    if (k == 'M' || k == 'V') finish();
    return true;
  }

  @override
  bool value(double v) {
    switch (_ask) {
      case _LightAsk.place:
        return false;
      case _LightAsk.side:
        _side = v;
        _ask = _LightAsk.up;
      case _LightAsk.up:
        _lens!.light = _now.copyWith(
          from: CadLight.towards(
            _side,
            v.clamp(-90.0, 90.0),
            withModel: _withModel,
          ),
        );
        finish();
      case _LightAsk.brightness:
        if (v < 20 || v > 300) {
          c.note(s.noteLightBrightness);
          return true;
        }
        _lens!.light = _now.copyWith(brightness: v / 100);
        finish();
    }
    return true;
  }

  /// What is offered stays as it is.
  @override
  void enter() {
    switch (_ask) {
      case _LightAsk.place:
        finish();
      case _LightAsk.side:
        value(_now.angles.$1);
      case _LightAsk.up:
        value(_now.angles.$2);
      case _LightAsk.brightness:
        value(_now.brightness * 100);
    }
  }

  @override
  void cancelled() => _lens?.light = _before;
}
