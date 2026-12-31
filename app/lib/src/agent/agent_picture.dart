part of 'agent_tools.dart';

final _directions = {
  'top': CadSceneController.top,
  'bottom': CadSceneController.bottom,
  'front': CadSceneController.front,
  'back': CadSceneController.back,
  'left': CadSceneController.left,
  'right': CadSceneController.right,
  'swiso': CadSceneController.southWest,
  'seiso': CadSceneController.southEast,
  'neiso': CadSceneController.northEast,
  'nwiso': CadSceneController.northWest,
};

/// An off-screen 3D picture from the plan needs a scene of its own.
/// Reuse it across camera changes, never across edits or space changes.
/// Keep the worker's copies of entities out of picking and editing.
class _PictureScenes {
  final _saved = Expando<(int, CadSpace, CadScene)>();

  Future<CadScene> of(CadViewController c) async {
    final version = c.contentVersion, space = c.space;
    final saved = _saved[c];
    if (saved != null && saved.$1 == version && saved.$2 == space) {
      return saved.$3;
    }
    final job = (c.drawing, c.entities, c.hiddenObjects);
    final scene = await compute(_build, job, debugLabel: 'MCP area picture');
    if (version != c.contentVersion || space != c.space) {
      throw const AgentRefusal(
        'The drawing changed while preparing the picture. Request it again.',
      );
    }
    _saved[c] = (version, space, scene);
    return scene;
  }

  static CadScene _build((CadDrawing, List<CadEntity>, Set<CadEntity>) job) =>
      CadScene.from(
        CadDisplayListBuilder(
          job.$1,
          spatial: true,
          hidden: job.$3,
        ).buildEntities(job.$2),
      );
}

/// An independent drawing picture. Never install this camera on a view,
/// even temporarily: doing so can also edit a paper-space viewport.
Future<ui.Image> _areaPicture(
  CadViewController c,
  CadSceneController? live,
  Map<String, dynamic> inputs,
  _PictureScenes pictures,
) async {
  const problem = AgentRefusal(
    'Give box [minX,minY,maxX,maxY] with positive spans and optional z_range [low,high]. Use finite coordinates within ±1e12.',
  );
  List<double> numbers(String key, int count) {
    final v = inputs[key];
    if (v is! List ||
        v.length != count ||
        v.any((n) => n is! num || !n.isFinite || n.abs() > 1e12)) {
      throw problem;
    }
    return v.cast<num>().map((n) => n.toDouble()).toList();
  }

  final [x, y, x1, y1] = numbers('box', 4);
  final dx = x1 - x, dy = y1 - y;
  if (dx < 1e-9 || dy < 1e-9) throw problem;
  final view = inputs['direction'];
  final from = view == null ? live?.camera : _directions[view];
  if (view != null && from == null) {
    throw const AgentRefusal('Choose a direction such as front or swiso.');
  }
  final size = c.viewportSize;
  if (size.isEmpty) throw const AgentRefusal('Open a drawing first.');
  final ratio = AgentTools._pictureScale(size);
  final w = (size.width * ratio).round().clamp(1, 1568);
  final h = (size.height * ratio).round().clamp(1, 1568);
  final background = Color(0xff000000 | c.background);
  final foreground = c.darkBackground ? 0xffffff : 0;
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.drawColor(background, BlendMode.src);
  if (from == null) {
    if (inputs.containsKey('z_range')) {
      throw const AgentRefusal('Give a 3D direction with z_range.');
    }
    final scale = math.min(w / dx, h / dy);
    final picture = CadPictureRecorder(
      displayList: c.displayList,
      origin: Offset(x + dx / 2, y + dy / 2),
      isLayerVisible: c.isLayerVisible,
      foreground: Color(0xff000000 | foreground),
      background: background,
      pixelsPerUnit: scale,
      images: c.images,
      showLineweights: c.showLineweights,
    ).record();
    canvas
      ..translate(w / 2, h / 2)
      ..scale(scale)
      ..drawPicture(picture);
    picture.dispose();
  } else {
    final scene = live?.shown ?? await pictures.of(c);
    final visible = Uint8List(scene.items.length);
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final (i, item) in scene.items.indexed) {
      if (!item.primitive.isShown(c.isLayerVisible) || item.isEmpty) continue;
      visible[i] = 1;
      final (a, b) = item.box;
      lo = math.min(lo, a.z + scene.origin.z);
      hi = math.max(hi, b.z + scene.origin.z);
    }
    if (inputs.containsKey('z_range')) {
      [lo, hi] = numbers('z_range', 2);
      if (hi < lo) throw problem;
    } else if (!lo.isFinite) {
      lo = hi = 0;
    }
    final middle =
        CadVec3(x + dx / 2, y + dy / 2, (lo + hi) / 2) - scene.origin;
    final (r, u, b) = (from.rightAxis, from.upAxis, from.backAxis);
    double span(CadVec3 v) =>
        v.x.abs() * dx + v.y.abs() * dy + v.z.abs() * (hi - lo);
    final s = math.min(w / span(r), h / span(u));
    final projection = CadMatrix(
      r.x * s,
      r.y * s,
      r.z * s,
      w / 2 - middle.dot(r) * s,
      -u.x * s,
      -u.y * s,
      -u.z * s,
      h / 2 + middle.dot(u) * s,
      b.x * s,
      b.y * s,
      b.z * s,
      -middle.dot(b) * s,
    );
    final style = live?.style ?? CadViewStyle.shadedWithEdges;
    final pixels = CadSceneRenderer(scene).render(
      projection,
      w,
      h,
      visible: visible,
      style: style,
      colors: CadSceneColors(background: c.background, foreground: foreground),
    );
    final decoded = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels.pixels,
      w,
      h,
      ui.PixelFormat.rgba8888,
      decoded.complete,
    );
    final image = await decoded.future;
    canvas.drawImage(image, Offset.zero, Paint());
    image.dispose();

    // The scene renderer leaves labels to Flutter. Project their own
    // planes and check the depth at the centre, as CadSceneView does.
    final o = scene.origin;
    for (final i in scene.texts) {
      if (visible[i] == 0) continue;
      final item = scene.items[i], run = item.primitive as CadTextRun;
      if (run.height * s < 3 || run.height * s > 400) continue;
      final plane =
          projection *
          (item.moved ?? CadMatrix.identity) *
          CadMatrix.translation(-o.x, -o.y, -o.z) *
          run.spatial!.plane!;
      final box = run.bounds;
      final mid = plane.map(
        CadVec3((box.minX + box.maxX) / 2, (box.minY + box.maxY) / 2),
      );
      if (style != CadViewStyle.wireframe &&
          pixels.depthAt(mid.x.floor(), mid.y.floor()) > mid.z + 2) {
        continue;
      }
      final label = CadPictureRecorder(
        displayList: CadDisplayList([run], layers: const []),
        origin: Offset(run.x, run.y),
        isLayerVisible: (_) => true,
        foreground: Color(0xff000000 | foreground),
      ).record();
      final at = plane.map(CadVec3(run.x, run.y));
      canvas
        ..save()
        ..transform(
          Float64List.fromList([
            plane.a,
            plane.d,
            0,
            0,
            -plane.b,
            -plane.e,
            0,
            0,
            0,
            0,
            1,
            0,
            at.x,
            at.y,
            0,
            1,
          ]),
        )
        ..drawPicture(label)
        ..restore();
      label.dispose();
    }
  }
  final picture = rec.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// Compose the requested area into a copy of the window. The off-screen
/// drawing occupies the same rectangle as the live drawing.
Future<ui.Image> _windowPicture(AgentWindow window, ui.Image area) async {
  final root = AgentTools._boundary(window, window: true);
  final drawing = window.drawingBoundary;
  if (root == null || drawing == null || !root.hasSize || !drawing.hasSize) {
    throw const AgentRefusal(
      'Show the drawing before requesting a window picture.',
    );
  }
  final scale = AgentTools._pictureScale(root.size);
  final rect =
      drawing.localToGlobal(Offset.zero, ancestor: root) & drawing.size;
  final frame = await root.toImage(pixelRatio: scale);
  try {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawImage(frame, Offset.zero, Paint())
      ..scale(scale)
      ..drawImageRect(
        area,
        Rect.fromLTWH(0, 0, area.width.toDouble(), area.height.toDouble()),
        rect,
        Paint(),
      );
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(frame.width, frame.height);
    } finally {
      picture.dispose();
    }
  } finally {
    frame.dispose();
  }
}
