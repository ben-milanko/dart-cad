import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gpu/gpu.dart' as gpu;

import '../cad_diagnostics.dart';
import 'scene_drawer.dart';

/// Makes a [SceneDrawer]; null where there is no way to a graphics card.
///
/// That is where Flutter draws with Skia, or the app doesn't ask for Flutter
/// GPU (`FLTEnableFlutterGPU` in Info.plist), which is still a preview. So it
/// is only used once it has drawn a small picture right.
Future<SceneDrawer? Function()?> openSceneGpu() => _opened ??= _open();
Future<SceneDrawer? Function()?>? _opened;

Future<SceneDrawer? Function()?> _open() async {
  final gpu.GpuContext context;
  try {
    context = gpu.gpuContext;
  } catch (_) {
    // There is no Impeller here, or no flag for it.
    CadDiagnostics.noGpu = 'Flutter GPU is off in this build or platform';
    return null;
  }
  try {
    final device = await _Device.open(context);
    if (await _works(device)) return () => _GpuSceneDrawer(device);
    debugPrint('3D view: the graphics card drew a wrong picture, not using it');
    CadDiagnostics.noGpu = 'it drew a wrong picture';
  } catch (e) {
    debugPrint('3D view: drawing without the graphics card ($e)');
    CadDiagnostics.noGpu = '$e';
  }
  return null;
}

/// Whether a triangle comes out in the right place and colour.
Future<bool> _works(_Device device) async {
  final scene = CadScene.from(
    CadDisplayList(
      [
        CadSkin(
          '',
          0xC08040,
          const [CadVec3.zero, CadVec3(12, 0), CadVec3(0, 12)],
          const [
            [0, 1, 2],
          ],
        ),
      ],
      layers: const [''],
    ),
  );
  final drawer = _GpuSceneDrawer(device);
  final image = drawer.draw(
    SceneShot(
      scene: scene,
      // From above, 2 pixels from the left and the bottom.
      view: const CadMatrix(1, 0, 0, 2, 0, -1, 0, 14, 0, 0, 1, 0),
      width: 16,
      height: 16,
      look: 0,
      style: CadViewStyle.shaded,
    ),
  );
  final bytes = await image.toByteData();
  image.dispose();
  drawer.dispose();
  if (bytes == null) return false;
  int at(int x, int y) => bytes.getUint32((y * 16 + x) * 4);
  bool near(int a, int b) {
    for (var s = 0; s < 32; s += 8) {
      if (((a >> s & 0xFF) - (b >> s & 0xFF)).abs() > 3) return false;
    }
    return true;
  }

  final lit = CadViewStyle.shaded.lit(0xC08040, 0.523 + 0.396);
  return near(at(4, 12), lit << 8 | 0xFF) && at(12, 4) == 0;
}

/// Bytes for the numbers of one draw: more than it takes, for a whole number
/// of them to fit in a block of a [gpu.HostBuffer], which can't tell when one
/// doesn't fit in what is left.
const _frameSize = 256;

/// What all drawers share.
class _Device {
  _Device(this.context, gpu.ShaderLibrary shaders)
    : face = context.createRenderPipeline(
        shaders['FaceVertex']!,
        shaders['FaceFragment']!,
        vertexLayout: const gpu.VertexLayout(
          buffers: [
            gpu.VertexBuffer(
              strideInBytes: _cornerSize * 4,
              attributes: [
                gpu.VertexAttribute(
                  name: 'position',
                  format: gpu.VertexFormat.float32x3,
                ),
                gpu.VertexAttribute(
                  name: 'normal',
                  format: gpu.VertexFormat.float32x3,
                  offsetInBytes: 12,
                ),
                gpu.VertexAttribute(
                  name: 'flat_normal',
                  format: gpu.VertexFormat.float32x3,
                  offsetInBytes: 24,
                ),
                gpu.VertexAttribute(
                  name: 'back',
                  format: gpu.VertexFormat.float32,
                  offsetInBytes: 36,
                ),
              ],
            ),
            gpu.VertexBuffer(
              strideInBytes: 8,
              attributes: [
                gpu.VertexAttribute(
                  name: 'paint',
                  format: gpu.VertexFormat.float32x2,
                ),
              ],
            ),
          ],
        ),
      ),
      line = context.createRenderPipeline(
        shaders['LineVertex']!,
        shaders['LineFragment']!,
        vertexLayout: const gpu.VertexLayout(
          buffers: [
            gpu.VertexBuffer(
              strideInBytes: 8,
              attributes: [
                gpu.VertexAttribute(
                  name: 'corner',
                  format: gpu.VertexFormat.float32x2,
                ),
              ],
            ),
            gpu.VertexBuffer(
              strideInBytes: _lineSize * 4,
              stepMode: gpu.VertexStepMode.instance,
              attributes: [
                gpu.VertexAttribute(
                  name: 'from',
                  format: gpu.VertexFormat.float32x3,
                ),
                gpu.VertexAttribute(
                  name: 'to',
                  format: gpu.VertexFormat.float32x3,
                  offsetInBytes: 12,
                ),
                gpu.VertexAttribute(
                  name: 'seed',
                  format: gpu.VertexFormat.float32,
                  offsetInBytes: 24,
                ),
              ],
            ),
            gpu.VertexBuffer(
              strideInBytes: 8,
              stepMode: gpu.VertexStepMode.instance,
              attributes: [
                gpu.VertexAttribute(
                  name: 'paint',
                  format: gpu.VertexFormat.float32x2,
                ),
              ],
            ),
          ],
        ),
      ),
      strip = context.createDeviceBufferWithCopy(
        ByteData.sublistView(
          Float32List.fromList(const [0, -1, 1, -1, 1, 1, 0, -1, 1, 1, 0, 1]),
        ),
      ) {
    faceFrame = face.vertexShader.getUniformSlot('Frame');
    lineFrame = line.vertexShader.getUniformSlot('Frame');
  }

  final gpu.GpuContext context;
  final gpu.RenderPipeline face, line;

  /// The two triangles a line is drawn as.
  final gpu.DeviceBuffer strip;
  late final gpu.UniformSlot faceFrame, lineFrame;

  static Future<_Device> open(gpu.GpuContext context) async {
    if (!context.doesSupportOffscreenMSAA) {
      throw UnsupportedError('no smooth edges');
    }
    const name = 'assets/scene.shaderbundle';
    ByteData bytes;
    try {
      bytes = await rootBundle.load('packages/dart_cad_viewer/$name');
    } on FlutterError {
      // The tests of this package itself.
      bytes = await rootBundle.load(name);
    }
    final shaders = await gpu.ShaderLibrary.fromBytes(bytes);
    return _Device(context, shaders!);
  }
}

/// Numbers per corner of a face, and per line.
const _cornerSize = 10, _lineSize = 7;

/// Items one after the other that have been moved in the same way.
class _Group {
  _Group(this.moved, this.face0, this.line0) : face1 = face0, line1 = line0;

  final CadMatrix? moved;
  final int face0, line0;
  int face1, line1;

  /// Its see-through triangles.
  Int32List glass = Int32List(0);
}

/// Areas one after the other in the same plane. These go in the drawing's
/// order, and against others by depth.
class _Areas {
  _Areas(this.moved, this.through, this.behind, this.point, this.normal);

  final CadMatrix? moved;
  final bool through, behind;
  final CadVec3 point, normal;

  /// Its corners.
  int first = 0, end = 0;
  int count = 0;
}

/// Buffers that take turns, so that none changes while it is being drawn
/// from.
class _Turns {
  _Turns(this._context);

  static const _count = 4;

  final gpu.GpuContext _context;
  final _all = List<gpu.DeviceBuffer?>.filled(_count, null);
  int _at = 0;

  gpu.BufferView put(TypedData data) {
    _at = (_at + 1) % _count;
    final size = math.max(16, data.lengthInBytes);
    var b = _all[_at];
    if (b == null || b.sizeInBytes < size || b.sizeInBytes > size * 4) {
      b = _all[_at] = _context.createDeviceBuffer(
        gpu.StorageMode.hostVisible,
        size,
      );
    }
    if (data.lengthInBytes > 0) {
      b
        ..overwrite(ByteData.sublistView(data))
        ..flush();
    }
    return gpu.BufferView(b, offsetInBytes: 0, lengthInBytes: size);
  }
}

class _GpuSceneDrawer implements SceneDrawer {
  _GpuSceneDrawer(this._device);

  final _Device _device;
  gpu.GpuContext get _context => _device.context;

  gpu.GpuImageSurface? _surface;
  gpu.Texture? _color, _depth;

  late final _whole = _Shape(_context), _standIn = _Shape(_context);

  late final gpu.HostBuffer _host = _context.createHostBuffer(
    blockLengthInBytes: 1 << 16,
  );

  @override
  void dispose() {
    // Dart frees what nothing points at.
    _surface = null;
    _color = _depth = null;
    _whole.drop();
    _standIn.drop();
  }

  @override
  ui.Image draw(SceneShot shot) {
    _size(shot.width, shot.height);
    _whole.show(shot);
    final standIn = shot.standIn;
    standIn == null ? _standIn.drop() : _standIn.show(standIn);

    final frame = _surface!.acquireNextFrame();
    final commands = _context.createCommandBuffer();
    try {
      final pass = commands.createRenderPass(
        gpu.RenderTarget.singleColor(
          gpu.ColorAttachment(
            texture: _color!,
            resolveTexture: frame.colorTexture,
            storeAction: gpu.StoreAction.multisampleResolve,
          ),
          depthStencilAttachment: gpu.DepthStencilAttachment(texture: _depth!),
        ),
      );
      _Pass(this, pass, shot, [_whole, if (standIn != null) _standIn]).run();
    } catch (_) {
      frame.discard();
      rethrow;
    }
    frame.present(commands);
    commands.submit();
    _host.reset();
    return _surface!.currentImage!;
  }

  void _size(int width, int height) {
    final surface = _surface;
    if (surface != null &&
        surface.width == width &&
        surface.height == height &&
        _color != null) {
      return;
    }
    if (surface == null) {
      // Not the default one: on Macs with a wide colour display that is one
      // that Flutter GPU has no name for and refuses.
      _surface = _context.createImageSurface(
        width,
        height,
        format: gpu.PixelFormat.r8g8b8a8UNormInt,
      );
    } else {
      surface.resize(width, height);
    }
    gpu.Texture target(gpu.PixelFormat format) => _context.createTexture(
      // On most cards these never leave the card's own small memory.
      gpu.StorageMode.deviceTransient,
      width,
      height,
      format: format,
      sampleCount: 4,
      enableShaderReadUsage: false,
    );
    _color = target(_surface!.format);
    _depth = target(_context.defaultDepthStencilFormat);
  }
}

/// A scene on the graphics card.
class _Shape {
  _Shape(this._context);

  final gpu.GpuContext _context;

  // Its shape, as seen from [_base].
  CadScene? _scene;
  CadVec3 _base = CadVec3.zero;
  int _moves = -1;
  late gpu.DeviceBuffer _corners, _lines;

  /// Where the corners of each area are, by item, and which triangle of
  /// [_middles] is where.
  var _areaCorners = <int, (int, int)>{};
  Float64List _areas = Float64List(0);
  Float32List _middles = Float32List(0);
  var _groups = <_Group>[];
  var _planes = <_Areas>[];

  // Its colours.
  Object? _look;
  CadViewStyle? _style;
  late gpu.BufferView _facePaint, _linePaint;
  late final _facePaints = _Turns(_context), _linePaints = _Turns(_context);
  late final _orders = _Turns(_context);
  (CadVec3, CadVec3)? _box;

  void drop() {
    _scene = null;
    _areas = Float64List(0);
    _middles = Float32List(0);
  }

  /// Gets [shot] ready to be drawn.
  void show(SceneShot shot) {
    _shape(shot);
    _paint(shot);
  }

  /// Copies the scene to the graphics card, unless it is there.
  void _shape(SceneShot shot) {
    final scene = shot.scene, m = shot.view;
    // Numbers on the card have 24 bits. Zoomed in far away from where they
    // count from, that is less than a pixel.
    final scale = math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    final middle = m.inverted().map(
      CadVec3(shot.width / 2, shot.height / 2, 0),
    );
    final off = (middle - _base).length * scale / (1 << 23);
    // A part that is being folded: only where its corners are is new.
    final same =
        scene != _scene &&
        _areaCorners.isEmpty &&
        identical(scene.faces, _scene?.faces) &&
        scene.lineCount == _scene!.lineCount &&
        scene.items.length == _scene!.items.length &&
        scene.moves == _moves;
    if (scene != _scene || off > 0.2) {
      if (scene != _scene) {
        _scene = scene;
        if (!same) _look = null;
        _findAreas(scene);
        final box = scene.box((_) => true);
        _base = box == null ? CadVec3.zero : (box.$1 + box.$2) * 0.5;
        if ((middle - _base).length * scale / (1 << 23) > 0.2) _base = middle;
      } else {
        _base = middle;
      }
      _upload(scene);
      if (same) {
        _box = _boxOf(scene, shot.visible);
      } else {
        _moves = -1;
      }
    }
    if (_moves != scene.moves) {
      _moves = scene.moves;
      _group(scene);
      _look = null;
    }
  }

  void _findAreas(CadScene scene) {
    final all = <Float64List>[];
    var at = scene.faceCount * 3;
    _areaCorners = {};
    for (final (i, item) in scene.items.indexed) {
      if (item.rings.$1 == item.rings.$2) continue;
      final t = areaTriangles(scene, item);
      if (t.isEmpty) continue;
      all.add(t);
      _areaCorners[i] = (at, at += t.length ~/ 3);
    }
    _areas = Float64List((at - scene.faceCount * 3) * 3);
    var to = 0;
    for (final t in all) {
      _areas.setAll(to, t);
      to += t.length;
    }
  }

  void _upload(CadScene scene) {
    final c = scene.corners, f = scene.faces, n = scene.normals;
    final bx = _base.x, by = _base.y, bz = _base.z;
    final own = f.length;
    final out = Float32List((own + _areas.length ~/ 3) * _cornerSize);
    _middles = Float32List(own);
    void flat(int at, double back) {
      final ax = out[at], ay = out[at + 1], az = out[at + 2];
      const b = _cornerSize, c = 2 * _cornerSize;
      final ux = out[at + b] - ax, uy = out[at + b + 1] - ay;
      final uz = out[at + b + 2] - az;
      final vx = out[at + c] - ax, vy = out[at + c + 1] - ay;
      final vz = out[at + c + 2] - az;
      final x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
      final l = math.sqrt(x * x + y * y + z * z);
      final k = l > 0 ? 1 / l : 0.0;
      for (var i = at; i < at + 3 * _cornerSize; i += _cornerSize) {
        out[i + 6] = x * k;
        out[i + 7] = y * k;
        out[i + 8] = z * k;
        out[i + 9] = back;
      }
    }

    var to = 0;
    for (var i = 0; i < own; i++, to += _cornerSize) {
      final p = f[i] * 3;
      out[to] = c[p] - bx;
      out[to + 1] = c[p + 1] - by;
      out[to + 2] = c[p + 2] - bz;
      out[to + 3] = n[i * 3];
      out[to + 4] = n[i * 3 + 1];
      out[to + 5] = n[i * 3 + 2];
      if (i % 3 != 2) continue;
      flat(to - 2 * _cornerSize, 1);
      const a = 2 * _cornerSize, b = _cornerSize;
      for (var k = 0; k < 3; k++) {
        _middles[i - 2 + k] =
            (out[to - a + k] + out[to - b + k] + out[to + k]) / 3;
      }
    }
    for (final MapEntry(key: i, value: (first, end)) in _areaCorners.entries) {
      final behind = (scene.items[i].primitive as CadFill).behind;
      for (var v = first; v < end; v++) {
        final p = (v - own) * 3, to = v * _cornerSize;
        out[to] = _areas[p] - bx;
        out[to + 1] = _areas[p + 1] - by;
        out[to + 2] = _areas[p + 2] - bz;
        if ((v - first) % 3 == 2) {
          flat(to - 2 * _cornerSize, behind ? 1.5 : 1);
        }
      }
    }
    _corners = _copy(out);

    final l = scene.lines, count = scene.lineCount;
    final lines = Float32List(count * _lineSize);
    for (var i = 0, p = 0, to = 0; i < count; i++, p += 6, to += _lineSize) {
      lines[to] = l[p] - bx;
      lines[to + 1] = l[p + 1] - by;
      lines[to + 2] = l[p + 2] - bz;
      lines[to + 3] = l[p + 3] - bx;
      lines[to + 4] = l[p + 4] - by;
      lines[to + 5] = l[p + 5] - bz;
      lines[to + 6] = i.toDouble();
    }
    _lines = _copy(lines);
  }

  gpu.DeviceBuffer _copy(Float32List data) =>
      _context.createDeviceBufferWithCopy(
        ByteData.sublistView(data.isEmpty ? Float32List(4) : data),
      );

  /// Finds what can be drawn in one go.
  void _group(CadScene scene) {
    _groups = [];
    for (final i in scene.items) {
      if (_groups.isEmpty || !identical(_groups.last.moved, i.moved)) {
        _groups.add(_Group(i.moved, i.faces.$1, i.lines.$1));
      }
      _groups.last
        ..face1 = i.faces.$2
        ..line1 = i.lines.$2;
    }
    final solid = <_Areas>[], clear = <_Areas>[];
    for (final MapEntry(key: i, value: (first, end)) in _areaCorners.entries) {
      final item = scene.items[i], p = item.primitive as CadFill;
      final at = (first - scene.faceCount * 3) * 3;
      CadVec3 corner(int k) => CadVec3(
        _areas[at + k * 3],
        _areas[at + k * 3 + 1],
        _areas[at + k * 3 + 2],
      );
      final a = corner(0);
      final n = (corner(1) - a).cross(corner(2) - a).normalized();
      final through = _alphaOf(p) < 256;
      final all = through ? clear : solid;
      final last = all.lastOrNull;
      final size = (item.high - item.low).length + (a - item.low).length;
      if (last == null ||
          last.end != first ||
          !identical(last.moved, item.moved) ||
          last.behind != p.behind ||
          last.normal.dot(n).abs() < 1 - 1e-9 ||
          (a - last.point).dot(last.normal).abs() > 1e-7 * (size + 1)) {
        all.add(_Areas(item.moved, through, p.behind, a, n)..first = first);
      }
      all.last
        ..end = end
        ..count += 1;
    }
    _planes = [...solid, ...clear];
  }

  /// How solid an area is, up to 256.
  static int _alphaOf(CadPrimitive p) {
    final tint =
        p.color == foregroundTranslucent ||
        p.color > 0 && p.color & translucentBit != 0;
    return ((tint ? 0.25 : 1) * p.opacity * 256) ~/ CadOpacity.opaque;
  }

  /// Gives everything its colour, unless that is the same as last time.
  void _paint(SceneShot shot) {
    if (_look == shot.look && _style == shot.style) return;
    _look = shot.look;
    _style = shot.style;
    final scene = shot.scene, style = shot.style, colors = shot.colors;
    final visible = shot.visible, selected = shot.selected, tints = shot.tints;
    final faces = Float32List((scene.faceCount * 3 + _areas.length ~/ 3) * 2);
    final lines = Float32List(scene.lineCount * 2);
    final glass = <int>[];
    var group = 0;
    void close() {
      _groups[group].glass = Int32List.fromList(glass);
      glass.clear();
    }

    for (final (i, item) in scene.items.indexed) {
      while (!identical(item.moved, _groups[group].moved)) {
        close();
        group++;
      }
      if (visible != null && visible[i] == 0) continue;
      final p = item.primitive;
      final chosen = selected != null && selected[i] != 0;
      int color(bool lit) {
        if (chosen) return colors.selected;
        if (tints != null && tints[i] >= 0) return tints[i];
        if (p.color < 0) return lit ? 0xC0C0C0 : colors.foreground;
        return p.color & 0xFFFFFF;
      }

      void fill(Float32List to, int first, int end, int color, double how) {
        final c = color.toDouble();
        for (var k = first * 2; k < end * 2; k += 2) {
          to[k] = c;
          to[k + 1] = how;
        }
      }

      if (p is CadSkin) {
        final (f0, f1) = item.faces;
        final alpha = style.isLit
            ? (p.opacity * 256 * style.faceOpacity) ~/ CadOpacity.opaque
            : 256;
        final own = !chosen && (tints == null || tints[i] < 0);
        final m = own && style.hasMaterials
            ? shot.materials?.elementAt(i)
            : null;
        // The finish is in front of how solid it is, see face.vert.
        fill(
          faces,
          f0 * 3,
          f1 * 3,
          m?.color ?? color(true),
          alpha / 256 + 2 * (m?.finish ?? CadFinish.plain).index,
        );
        if (alpha < 256) {
          for (var t = f0; t < f1; t++) {
            glass.add(t);
          }
        }
      } else if (_areaCorners[i] case (final first, final end)?) {
        fill(faces, first, end, color(false), _alphaOf(p) / 256);
      }

      final (l0, l1) = item.lines;
      if (l0 == l1 || item.ofPart && !style.hasEdges && !chosen) continue;
      var c = color(false);
      if (item.ofPart && style.isLit && !chosen) {
        c = color(true);
        // Edges would be lost against faces of their own colour.
        if (style.faceOpacity == 1) {
          c =
              (c >> 16 & 0xFF) * 3 ~/ 10 << 16 |
              (c >> 8 & 0xFF) * 3 ~/ 10 << 8 |
              (c & 0xFF) * 3 ~/ 10;
        }
      }
      fill(lines, l0, l1, c, item.ofPart ? 2 : 1);
    }
    if (_groups.isNotEmpty) close();
    _facePaint = _facePaints.put(faces);
    _linePaint = _linePaints.put(lines);

    _box = _boxOf(scene, visible);
  }

  static (CadVec3, CadVec3)? _boxOf(CadScene scene, Uint8List? visible) {
    var x0 = double.infinity, y0 = x0, z0 = x0;
    var x1 = double.negativeInfinity, y1 = x1, z1 = x1;
    for (final (i, item) in scene.items.indexed) {
      if (item.isEmpty || visible != null && visible[i] == 0) continue;
      final (a, b) = item.box;
      x0 = math.min(x0, a.x);
      y0 = math.min(y0, a.y);
      z0 = math.min(z0, a.z);
      x1 = math.max(x1, b.x);
      y1 = math.max(y1, b.y);
      z1 = math.max(z1, b.z);
    }
    return x0 > x1 ? null : (CadVec3(x0, y0, z0), CadVec3(x1, y1, z1));
  }

  /// The triangles [glass] from back to front as seen by [m].
  gpu.BufferView _order(Int32List glass, CadMatrix m) {
    final n = glass.length, at = _middles;
    final z = Float32List(n);
    var low = double.infinity, high = double.negativeInfinity;
    for (var i = 0; i < n; i++) {
      final t = glass[i] * 3;
      final d = m.g * at[t] + m.h * at[t + 1] + m.i * at[t + 2];
      z[i] = d;
      if (d < low) low = d;
      if (d > high) high = d;
    }
    // Counting how many are at each depth is much quicker than comparing.
    const steps = 1 << 16;
    final k = high > low ? (steps - 1) / (high - low) : 0.0;
    final starts = Int32List(steps + 1);
    final step = Uint16List(n);
    for (var i = 0; i < n; i++) {
      final s = step[i] = ((z[i] - low) * k).toInt();
      starts[s + 1]++;
    }
    for (var i = 0; i < steps; i++) {
      starts[i + 1] += starts[i];
    }
    final out = Uint32List(n * 3);
    for (var i = 0; i < n; i++) {
      final to = starts[step[i]]++ * 3, t = glass[i] * 3;
      out[to] = t;
      out[to + 1] = t + 1;
      out[to + 2] = t + 2;
    }
    return _orders.put(out);
  }
}

/// How the fragment shader colours faces.
enum _Light { none, paper, shaded, realistic, conceptual, grey }

/// One picture being drawn.
class _Pass {
  _Pass(this.drawer, this.pass, this.shot, this.shapes) {
    _measure();
  }

  final _GpuSceneDrawer drawer;

  /// What to draw, and which of it is being drawn.
  final List<_Shape> shapes;
  late _Shape of = shapes.first;
  final gpu.RenderPass pass;
  final SceneShot shot;

  /// Depth on the card is this times that in pixels, plus the other.
  double _depthBy = 1, _depthPlus = 0;

  double get _near => shot.eye == null ? 0 : 1 / shot.eye!;

  void _measure() {
    final m = shot.view, eye = shot.eye, o = shot.scene.origin;
    var low = double.infinity, high = double.negativeInfinity;
    void add(CadVec3 p) {
      final z = m.g * p.x + m.h * p.y + m.i * p.z + m.tz;
      low = math.min(low, z);
      high = math.max(high, z);
    }

    for (final (a, b) in shapes.map((s) => s._box).nonNulls) {
      for (var i = 0; i < 8; i++) {
        add(
          CadVec3(
            i & 1 == 0 ? a.x : b.x,
            i & 2 == 0 ? a.y : b.y,
            i & 4 == 0 ? a.z : b.z,
          ),
        );
      }
    }
    for (final mark in shot.marks) {
      for (final p in mark.triangles) {
        add(p - o);
      }
    }
    if (low > high) low = high = 0;
    // Faces are drawn up to this much further back, and marks nearer.
    final room = 40.0 * shot.lineWidth;
    low -= room;
    high += room;
    if (eye != null) {
      high = math.min(high, eye * 0.98);
      low = math.min(low, high - 1);
      low = low / (1 - low / eye) - room;
      high = high / (1 - high / eye);
    }
    _depthBy = 1 / (high - low);
    _depthPlus = -low * _depthBy;
  }

  void run() {
    final style = shot.style;
    pass
      ..setPrimitiveType(gpu.PrimitiveType.triangle)
      ..setCullMode(gpu.CullMode.none)
      ..setColorBlendEquation(gpu.ColorBlendEquation());

    if (!style.isWireframe) {
      _depth(gpu.CompareFunction.greater, write: true);
      _blend(false);
      for (of in shapes) {
        for (final g in of._groups) {
          _faces(g.moved, g.face0 * 3, g.face1 * 3, _light);
        }
      }
    }
    // A stand-in has no areas.
    of = shapes.first;
    for (final a in of._planes) {
      _depth(gpu.CompareFunction.greaterEqual, write: a.count == 1);
      _blend(a.through);
      if (a.through) pass.setDepthWriteEnable(false);
      _faces(a.moved, a.first, a.end, _Light.none, glass: a.through);
      if (a.through || a.count == 1) continue;
      // Now that they are over one another in the right order, their depth.
      pass
        ..setDepthWriteEnable(true)
        ..setColorBlendEnable(true)
        ..setColorBlendEquation(
          gpu.ColorBlendEquation(
            sourceColorBlendFactor: gpu.BlendFactor.zero,
            destinationColorBlendFactor: gpu.BlendFactor.one,
            sourceAlphaBlendFactor: gpu.BlendFactor.zero,
            destinationAlphaBlendFactor: gpu.BlendFactor.one,
          ),
        );
      _faces(a.moved, a.first, a.end, _Light.none);
      pass.setColorBlendEquation(gpu.ColorBlendEquation());
    }
    if (style.isLit) {
      _depth(gpu.CompareFunction.greaterEqual, write: false);
      _blend(true);
      for (of in shapes) {
        for (final g in of._groups) {
          if (g.glass.isEmpty) continue;
          final m = _viewOf(g.moved);
          _bindFaces(m, _light, glass: true);
          pass.bindIndexBuffer(of._order(g.glass, m), gpu.IndexType.int32);
          _bindCorners(of._corners, of._facePaint, 0, _allCorners);
          pass.drawIndexed(g.glass.length * 3);
        }
      }
    }

    _depth(
      style.isWireframe
          ? gpu.CompareFunction.always
          : gpu.CompareFunction.greaterEqual,
      write: false,
    );
    _blend(false);
    final sketch = style == CadViewStyle.sketchy;
    for (var stroke = 0; stroke <= (sketch ? 2 : 0); stroke++) {
      for (of in shapes) {
        for (final g in of._groups) {
          if (g.line0 == g.line1) continue;
          _bindLines(_viewOf(g.moved), shot.lineWidth, stroke, sketch);
          pass
            ..bindVertexBuffer(
              _part(of._lines, g.line0, g.line1, _lineSize * 4),
              slot: 1,
            )
            ..bindVertexBuffer(
              _part(of._linePaint.buffer, g.line0, g.line1, 8),
              slot: 2,
            )
            ..draw(6, instanceCount: g.line1 - g.line0);
        }
      }
    }
    of = shapes.first;
    for (final mark in shot.marks) {
      _mark(mark);
    }
  }

  int get _allCorners => of._corners.sizeInBytes ~/ (_cornerSize * 4);

  late final _lamp = shot.light.seenBy(shot.view);

  _Light get _light => switch (shot.style) {
    CadViewStyle.wireframe ||
    CadViewStyle.hidden ||
    CadViewStyle.sketchy => _Light.paper,
    CadViewStyle.realistic => _Light.realistic,
    CadViewStyle.conceptual => _Light.conceptual,
    CadViewStyle.shadesOfGray => _Light.grey,
    CadViewStyle.shaded ||
    CadViewStyle.shadedWithEdges ||
    CadViewStyle.xRay => _Light.shaded,
  };

  void _depth(gpu.CompareFunction how, {required bool write}) => pass
    ..setDepthCompareOperation(how)
    ..setDepthWriteEnable(write);

  void _blend(bool on) => pass.setColorBlendEnable(on);

  static gpu.BufferView _part(gpu.DeviceBuffer b, int from, int to, int size) =>
      gpu.BufferView(
        b,
        offsetInBytes: from * size,
        lengthInBytes: (to - from) * size,
      );

  /// From what is on the card to pixels, from the middle of the picture.
  CadMatrix _viewOf(CadMatrix? moved) {
    final b = of._base;
    final m =
        CadMatrix.translation(-shot.width / 2, -shot.height / 2) * shot.view;
    return (moved == null ? m : m * moved) *
        CadMatrix.translation(b.x, b.y, b.z);
  }

  void _faces(
    CadMatrix? moved,
    int first,
    int end,
    _Light light, {
    bool glass = false,
  }) {
    if (first == end) return;
    _bindFaces(_viewOf(moved), light, glass: glass);
    _bindCorners(of._corners, of._facePaint, first, end);
    pass.draw(end - first);
  }

  void _bindCorners(
    gpu.DeviceBuffer corners,
    gpu.BufferView paint,
    int first,
    int end,
  ) => pass
    ..bindVertexBuffer(_part(corners, first, end, _cornerSize * 4))
    ..bindVertexBuffer(_part(paint.buffer, first, end, 8), slot: 1);

  void _bindFaces(
    CadMatrix m,
    _Light light, {
    required bool glass,
    double lift = 0,
  }) {
    final paper = shot.colors.background;
    final frame = _frame(
      m,
      shot.lineWidth,
      lift: lift,
      glass: glass,
      last: [
        (paper >> 16 & 0xFF) / 255,
        (paper >> 8 & 0xFF) / 255,
        (paper & 0xFF) / 255,
        light.index.toDouble(),
        ...[_lamp.x, _lamp.y, _lamp.z, _lamp.all],
      ],
    );
    pass
      ..clearBindings()
      ..bindPipeline(drawer._device.face)
      ..bindUniform(drawer._device.faceFrame, frame);
  }

  /// Faces and lines each have a uniform of their own. What was bound for the
  /// one isn't replaced by binding that of the other, and would be used for
  /// it: that is why both let go of everything first.
  void _bindLines(CadMatrix m, int width, int stroke, bool sketch) => pass
    ..clearBindings()
    ..bindPipeline(drawer._device.line)
    ..bindUniform(
      drawer._device.lineFrame,
      _frame(m, width, last: [stroke.toDouble(), sketch ? 1 : 0, 0, 0]),
    )
    ..bindVertexBuffer(_part(drawer._device.strip, 0, 6, 8));

  gpu.BufferView _frame(
    CadMatrix m,
    int lineWidth, {
    double lift = 0,
    bool glass = false,
    required List<double> last,
  }) {
    final data = Float32List(_frameSize ~/ 4)
      ..setAll(0, [
        m.a, m.d, m.g, 0, //
        m.b, m.e, m.h, 0,
        m.c, m.f, m.i, 0,
        m.tx, m.ty, m.tz, 1,
        shot.width / 2, shot.height / 2, _near, lineWidth.toDouble(),
        _depthBy, _depthPlus, lift, glass ? 1 : 0,
        ...last,
      ]);
    final all = drawer._host.emplace(ByteData.sublistView(data));
    // The first of a new block comes with all of it.
    return gpu.BufferView(
      all.buffer,
      offsetInBytes: all.offsetInBytes,
      lengthInBytes: _frameSize,
    );
  }

  /// For this picture only. Not from [_GpuSceneDrawer._host], which fails when
  /// something is bigger than what is left of its present block.
  gpu.BufferView _once(Float32List data) {
    final bytes = ByteData.sublistView(data);
    return gpu.BufferView(
      drawer._context.createDeviceBufferWithCopy(bytes),
      offsetInBytes: 0,
      lengthInBytes: bytes.lengthInBytes,
    );
  }

  void _mark(CadSceneMark mark) {
    final o = shot.scene.origin + of._base;
    final color = mark.color.toDouble();
    final m = _viewOf(null);
    if (mark.triangles.length >= 3) {
      final t = mark.triangles, n = t.length ~/ 3 * 3;
      final corners = Float32List(n * _cornerSize), paint = Float32List(n * 2);
      final solid = math.min(255, (mark.opacity * 256).round()) / 256;
      for (var i = 0; i < n; i++) {
        final p = t[i] - o, a = t[i - i % 3];
        final flat = (t[i - i % 3 + 1] - a)
            .cross(t[i - i % 3 + 2] - a)
            .normalized();
        corners.setAll(i * _cornerSize, [
          p.x, p.y, p.z, //
          flat.x, flat.y, flat.z,
          flat.x, flat.y, flat.z,
          1,
        ]);
        paint[i * 2] = mark.colors?[i ~/ 3].toDouble() ?? color;
        paint[i * 2 + 1] = solid;
      }
      _depth(
        mark.through
            ? gpu.CompareFunction.always
            : gpu.CompareFunction.greaterEqual,
        write: false,
      );
      _blend(true);
      // It lies on a face, more often than not.
      _bindFaces(m, _Light.none, glass: solid < 0.999, lift: 0.5);
      pass
        ..bindVertexBuffer(_once(corners))
        ..bindVertexBuffer(_once(paint), slot: 1)
        ..draw(n);
    }
    if (mark.lines.length >= 2) {
      final l = mark.lines, n = l.length ~/ 2;
      final lines = Float32List(n * _lineSize), paint = Float32List(n * 2);
      for (var i = 0; i < n; i++) {
        final a = l[i * 2] - o, b = l[i * 2 + 1] - o;
        lines.setAll(i * _lineSize, [a.x, a.y, a.z, b.x, b.y, b.z, 0]);
        paint[i * 2] = color;
        paint[i * 2 + 1] = 1;
      }
      _depth(
        mark.through || shot.style.isWireframe
            ? gpu.CompareFunction.always
            : gpu.CompareFunction.greaterEqual,
        write: false,
      );
      _blend(false);
      _bindLines(m, shot.lineWidth * mark.lineWidth, 0, false);
      pass
        ..bindVertexBuffer(_once(lines), slot: 1)
        ..bindVertexBuffer(_once(paint), slot: 2)
        ..draw(6, instanceCount: n);
    }
  }
}
