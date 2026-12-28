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

/// `(uploadedChunks, reusedChunks, uploadedPaints)` of the most recent
/// primary-scene draw, for tests.
@visibleForTesting
(int, int, int) sceneGpuLastStats() => (
  _Shape.lastUploadedChunks,
  _Shape.lastReusedChunks,
  _Shape.lastUploadedPaints,
);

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

/// A contiguous range of faces and lines within one [_Chunk] belonging to a
/// [_Group].
class _GroupSlice {
  _GroupSlice(this.chunkIndex, this.face0, this.face1, this.line0, this.line1);

  final int chunkIndex;
  final int face0, line0;
  int face1, line1;
}

/// Items one after the other that have been moved in the same way.
class _Group {
  _Group(this.moved);

  final CadMatrix? moved;
  final slices = <_GroupSlice>[];

  /// Its see-through triangles as parallel (chunk index, local triangle index)
  /// arrays.
  Int32List glassChunks = Int32List(0);
  Int32List glassTris = Int32List(0);
}

/// A contiguous range of filled-area corners within one [_Chunk].
class _AreaSlice {
  _AreaSlice(this.chunkIndex, this.first, this.end);

  final int chunkIndex;
  final int first;
  int end;
}

/// Areas one after the other in the same plane. These go in the drawing's
/// order, and against others by depth.
class _Areas {
  _Areas(
    this.moved,
    this.through,
    this.behind,
    this.point,
    this.normal,
    this.lastOrd,
  );

  final CadMatrix? moved;
  final bool through, behind;
  final CadVec3 point, normal;

  final slices = <_AreaSlice>[];
  int lastOrd;
  int count = 0;
}

/// One slice of a [CadScene] uploaded to its own GPU buffers, so edits that
/// touch one part leave all other chunks on the graphics card untouched.
class _Chunk {
  _Chunk({
    required this.primitives,
    required this.corners,
    required this.lines,
    required this.middles,
    required this.areaCorners,
    required this.areas,
    required this.faceCount,
    required this.cornerCount,
    required this.lineCount,
    required this.hasEndless,
    required this.item0,
    required this.item1,
    required this.baseFace,
    required this.baseLine,
  });

  final List<CadPrimitive> primitives;
  final gpu.DeviceBuffer corners, lines;
  final Float32List middles;

  /// Local item index (0 .. primitives.length - 1) -> (first, end) corner
  /// range inside [corners] (starting at `faceCount * 3`).
  final Map<int, (int, int)> areaCorners;

  /// Area triangle coordinates relative to [CadScene.origin].
  final Float64List areas;
  final int faceCount, cornerCount, lineCount;
  final bool hasEndless;

  int item0, item1;
  int baseFace, baseLine;

  // Per-chunk cached paint buffers and inputs.
  gpu.DeviceBuffer? facePaint, linePaint;
  CadViewStyle? _paintStyle;
  int _paintFg = 0, _paintBg = 0, _paintSel = 0;
  Uint8List? _vis, _sel, _isGlass;
  Int32List? _tint;
  List<CadMaterial?>? _mat;

  bool matches(List<CadSceneItem> items, int start, int end) {
    if (hasEndless || end - start != primitives.length) return false;
    for (var i = 0; i < primitives.length; i++) {
      if (!identical(primitives[i], items[start + i].primitive)) return false;
    }
    return true;
  }

  void copyPaintFrom(_Chunk other) {
    facePaint = other.facePaint;
    linePaint = other.linePaint;
    _paintStyle = other._paintStyle;
    _paintFg = other._paintFg;
    _paintBg = other._paintBg;
    _paintSel = other._paintSel;
    _vis = other._vis;
    _sel = other._sel;
    _isGlass = other._isGlass;
    _tint = other._tint;
    _mat = other._mat;
  }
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

  late final _whole = _Shape(_context, recordStats: true),
      _standIn = _Shape(_context);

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

/// A scene on the graphics card, split into chunks so edits only upload what
/// changed.
class _Shape {
  _Shape(this._context, {this.recordStats = false});

  /// Diagnostic counters from the most recent main-scene draw, for tests.
  @visibleForTesting
  static int lastUploadedChunks = 0;
  @visibleForTesting
  static int lastReusedChunks = 0;
  @visibleForTesting
  static int lastUploadedPaints = 0;

  static const _minChunkItems = 256;
  static const _maxChunkItems = 2048;
  static const _bigChunkGeom = 256;
  static const _maxChunkGeom = 16384;

  final gpu.GpuContext _context;
  final bool recordStats;

  late final gpu.DeviceBuffer _emptyBuffer = _context
      .createDeviceBufferWithCopy(ByteData.sublistView(Float32List(4)));

  // Its shape, as seen from [_base].
  CadScene? _scene;
  CadVec3 _base = CadVec3.zero;
  int _moves = -1;
  var _chunks = <_Chunk>[];
  var _groups = <_Group>[];
  var _planes = <_Areas>[];

  // Its colours.
  Object? _look;
  CadViewStyle? _style;
  late final _orders = _Turns(_context);
  (CadVec3, CadVec3)? _box;

  void drop() {
    _scene = null;
    _chunks = [];
    _groups = [];
    _planes = [];
    _look = null;
    _style = null;
    _moves = -1;
  }

  /// Gets [shot] ready to be drawn.
  void show(SceneShot shot) {
    _shape(shot);
    _paint(shot);
  }

  static int _entityEnd(List<CadSceneItem> items, int i) {
    final s = items[i].source;
    var end = i + 1;
    if (s != null) {
      while (end < items.length && identical(items[end].source, s)) {
        end++;
      }
    }
    return end;
  }

  static int _chunkEnd(List<CadSceneItem> items, int start) {
    var end = _entityEnd(items, start);
    var geom =
        (items[end - 1].faces.$2 - items[start].faces.$1) +
        (items[end - 1].lines.$2 - items[start].lines.$1);
    if (geom >= _bigChunkGeom || end - start >= _maxChunkItems) return end;
    while (end < items.length) {
      if (end - start >= _minChunkItems &&
          identityHashCode(items[end].primitive) & 1023 == 0) {
        break;
      }
      final nextEnd = _entityEnd(items, end);
      final nextGeom =
          (items[nextEnd - 1].faces.$2 - items[end].faces.$1) +
          (items[nextEnd - 1].lines.$2 - items[end].lines.$1);
      if (nextGeom >= _bigChunkGeom ||
          nextEnd - start > _maxChunkItems ||
          geom + nextGeom > _maxChunkGeom) {
        break;
      }
      end = nextEnd;
      geom += nextGeom;
    }
    return end;
  }

  /// Copies the scene to the graphics card, reusing unchanged chunks.
  void _shape(SceneShot shot) {
    final scene = shot.scene, m = shot.view;
    // Numbers on the card have 24 bits. Zoomed in far away from where they
    // count from, that is less than a pixel.
    final scale = math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    final middle = m.inverted().map(
      CadVec3(shot.width / 2, shot.height / 2, 0),
    );
    final sameOrigin = _scene != null && scene.origin == _scene!.origin;
    final off = (middle - _base).length * scale / (1 << 23);
    final keepBase = sameOrigin && off <= 0.2;
    // A part that is being folded: only where its corners are is new.
    final same =
        scene != _scene &&
        _chunks.length == 1 &&
        _chunks.first.areaCorners.isEmpty &&
        identical(scene.faces, _scene?.faces) &&
        scene.lineCount == _scene!.lineCount &&
        scene.items.length == _scene!.items.length &&
        scene.moves == _moves;

    if (scene != _scene || !keepBase) {
      if (!keepBase) {
        if (!sameOrigin) {
          final box = scene.box((_) => true);
          _base = box == null ? CadVec3.zero : (box.$1 + box.$2) * 0.5;
          if ((middle - _base).length * scale / (1 << 23) > 0.2) {
            _base = middle;
          }
        } else {
          _base = middle;
        }
      }
      if (same) {
        final prev = _chunks.first;
        final next = _uploadChunk(scene, 0, scene.items.length)
          ..copyPaintFrom(prev);
        _chunks = [next];
        _scene = scene;
        _box = _boxOf(scene, shot.visible);
        if (recordStats) {
          lastUploadedChunks = 1;
          lastReusedChunks = 0;
        }
      } else {
        final old = Map<CadPrimitive, _Chunk>.identity();
        if (keepBase) {
          for (final c in _chunks) {
            if (!c.hasEndless && c.primitives.isNotEmpty) {
              old[c.primitives.first] = c;
            }
          }
        }
        final items = scene.items;
        final next = <_Chunk>[];
        var uploaded = 0, reused = 0;
        for (var start = 0; start < items.length;) {
          final end = _chunkEnd(items, start);
          final first = items[start].primitive;
          final candidate = old[first];
          if (candidate != null && candidate.matches(items, start, end)) {
            old.remove(first);
            candidate
              ..item0 = start
              ..item1 = end
              ..baseFace = items[start].faces.$1
              ..baseLine = items[start].lines.$1;
            next.add(candidate);
            reused++;
          } else {
            next.add(_uploadChunk(scene, start, end));
            uploaded++;
          }
          start = end;
        }
        _chunks = next;
        _scene = scene;
        _look = null;
        _moves = -1;
        if (recordStats) {
          lastUploadedChunks = uploaded;
          lastReusedChunks = reused;
        }
      }
    } else if (recordStats) {
      lastUploadedChunks = 0;
      lastReusedChunks = _chunks.length;
    }

    if (_moves != scene.moves) {
      _moves = scene.moves;
      _group(scene);
      _look = null;
    }
  }

  _Chunk _uploadChunk(CadScene scene, int item0, int item1) {
    final items = scene.items;
    final n = item1 - item0;
    final prims = List<CadPrimitive>.generate(
      n,
      (k) => items[item0 + k].primitive,
      growable: false,
    );
    final baseFace = items[item0].faces.$1;
    final faceCount = items[item1 - 1].faces.$2 - baseFace;
    final baseLine = items[item0].lines.$1;
    final lineCount = items[item1 - 1].lines.$2 - baseLine;

    var hasEndless = false;
    final areaParts = <Float64List>[];
    final areaCorners = <int, (int, int)>{};
    var at = faceCount * 3;
    for (var k = 0; k < n; k++) {
      final item = items[item0 + k];
      final p = item.primitive;
      if (p is CadStroke && p.endlessFrom != null) hasEndless = true;
      if (item.rings.$1 == item.rings.$2) continue;
      final t = areaTriangles(scene, item);
      if (t.isEmpty) continue;
      areaParts.add(t);
      areaCorners[k] = (at, at += t.length ~/ 3);
    }
    final areas = Float64List((at - faceCount * 3) * 3);
    var aTo = 0;
    for (final t in areaParts) {
      areas.setAll(aTo, t);
      aTo += t.length;
    }

    final c = scene.corners, f = scene.faces, norms = scene.normals;
    final bx = _base.x, by = _base.y, bz = _base.z;
    final own = faceCount * 3;
    final cornerCount = own + areas.length ~/ 3;
    final out = Float32List(cornerCount * _cornerSize);
    final middles = Float32List(own);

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
    final faceStart = baseFace * 3;
    for (var loc = 0; loc < own; loc++, to += _cornerSize) {
      final gi = faceStart + loc;
      final p = f[gi] * 3;
      out[to] = c[p] - bx;
      out[to + 1] = c[p + 1] - by;
      out[to + 2] = c[p + 2] - bz;
      out[to + 3] = norms[gi * 3];
      out[to + 4] = norms[gi * 3 + 1];
      out[to + 5] = norms[gi * 3 + 2];
      if (loc % 3 != 2) continue;
      flat(to - 2 * _cornerSize, 1);
      const a = 2 * _cornerSize, b = _cornerSize;
      for (var k = 0; k < 3; k++) {
        middles[loc - 2 + k] =
            (out[to - a + k] + out[to - b + k] + out[to + k]) / 3;
      }
    }
    for (final MapEntry(key: k, value: (first, end)) in areaCorners.entries) {
      final behind = (items[item0 + k].primitive as CadFill).behind;
      for (var v = first; v < end; v++) {
        final p = (v - own) * 3, vto = v * _cornerSize;
        out[vto] = areas[p] - bx;
        out[vto + 1] = areas[p + 1] - by;
        out[vto + 2] = areas[p + 2] - bz;
        if ((v - first) % 3 == 2) {
          flat(vto - 2 * _cornerSize, behind ? 1.5 : 1);
        }
      }
    }
    final cornersBuf = _copy(out);

    final l = scene.lines;
    final lines = Float32List(lineCount * _lineSize);
    for (
      var loc = 0, p = baseLine * 6, lto = 0;
      loc < lineCount;
      loc++, p += 6, lto += _lineSize
    ) {
      lines[lto] = l[p] - bx;
      lines[lto + 1] = l[p + 1] - by;
      lines[lto + 2] = l[p + 2] - bz;
      lines[lto + 3] = l[p + 3] - bx;
      lines[lto + 4] = l[p + 4] - by;
      lines[lto + 5] = l[p + 5] - bz;
      lines[lto + 6] = loc.toDouble();
    }
    final linesBuf = _copy(lines);

    return _Chunk(
      primitives: prims,
      corners: cornersBuf,
      lines: linesBuf,
      middles: middles,
      areaCorners: areaCorners,
      areas: areas,
      faceCount: faceCount,
      cornerCount: cornerCount,
      lineCount: lineCount,
      hasEndless: hasEndless,
      item0: item0,
      item1: item1,
      baseFace: baseFace,
      baseLine: baseLine,
    );
  }

  gpu.DeviceBuffer _copy(Float32List data) => data.isEmpty
      ? _emptyBuffer
      : _context.createDeviceBufferWithCopy(ByteData.sublistView(data));

  /// Finds what can be drawn in one go.
  void _group(CadScene scene) {
    _groups = [];
    final items = scene.items;
    for (var ci = 0; ci < _chunks.length; ci++) {
      final chunk = _chunks[ci];
      final bf = chunk.baseFace, bl = chunk.baseLine;
      for (var i = chunk.item0; i < chunk.item1; i++) {
        final item = items[i];
        final lf0 = item.faces.$1 - bf, lf1 = item.faces.$2 - bf;
        final ll0 = item.lines.$1 - bl, ll1 = item.lines.$2 - bl;
        if (_groups.isEmpty || !identical(_groups.last.moved, item.moved)) {
          _groups.add(_Group(item.moved));
        }
        final g = _groups.last;
        if (g.slices.isEmpty || g.slices.last.chunkIndex != ci) {
          g.slices.add(_GroupSlice(ci, lf0, lf1, ll0, ll1));
        } else {
          g.slices.last
            ..face1 = lf1
            ..line1 = ll1;
        }
      }
    }
    final solid = <_Areas>[], clear = <_Areas>[];
    var areaOrd = 0;
    for (var ci = 0; ci < _chunks.length; ci++) {
      final chunk = _chunks[ci];
      final areas = chunk.areas;
      final own = chunk.faceCount * 3;
      for (final MapEntry(key: k, value: (first, end))
          in chunk.areaCorners.entries) {
        final item = items[chunk.item0 + k], p = item.primitive as CadFill;
        final at = (first - own) * 3;
        CadVec3 corner(int j) => CadVec3(
          areas[at + j * 3],
          areas[at + j * 3 + 1],
          areas[at + j * 3 + 2],
        );
        final a = corner(0);
        final n = (corner(1) - a).cross(corner(2) - a).normalized();
        final through = _alphaOf(p) < 256;
        final all = through ? clear : solid;
        final last = all.lastOrNull;
        final size = (item.high - item.low).length + (a - item.low).length;
        if (last == null ||
            last.lastOrd + 1 != areaOrd ||
            !identical(last.moved, item.moved) ||
            last.behind != p.behind ||
            last.normal.dot(n).abs() < 1 - 1e-9 ||
            (a - last.point).dot(last.normal).abs() > 1e-7 * (size + 1)) {
          all.add(_Areas(item.moved, through, p.behind, a, n, areaOrd));
        }
        final run = all.last;
        if (run.slices.isNotEmpty &&
            run.slices.last.chunkIndex == ci &&
            run.slices.last.end == first) {
          run.slices.last.end = end;
        } else {
          run.slices.add(_AreaSlice(ci, first, end));
        }
        run
          ..lastOrd = areaOrd
          ..count += 1;
        areaOrd++;
      }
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

  static bool _chunkPaintMatches(
    _Chunk c,
    CadViewStyle style,
    CadSceneColors colors,
    Uint8List? visible,
    Uint8List? selected,
    Int32List? tints,
    List<CadMaterial?>? materials,
  ) {
    if (c.facePaint == null ||
        c.linePaint == null ||
        c._paintStyle != style ||
        c._paintFg != colors.foreground ||
        c._paintBg != colors.background ||
        c._paintSel != colors.selected) {
      return false;
    }
    final vis = c._vis!, sel = c._sel!, tint = c._tint!;
    final mat = c._mat;
    final useMat = style.hasMaterials;
    final n = c.primitives.length, base = c.item0;
    for (var k = 0; k < n; k++) {
      final i = base + k;
      final v = visible == null ? 1 : visible[i];
      if (vis[k] != v) return false;
      final s = selected == null ? 0 : selected[i];
      if (sel[k] != s) return false;
      final t = tints == null ? -1 : tints[i];
      if (tint[k] != t) return false;
      if (useMat) {
        final m = materials?[i];
        final prev = mat?[k];
        if (prev?.color != m?.color || prev?.finish != m?.finish) return false;
      }
    }
    return true;
  }

  /// Gives everything its colour, updating only chunks whose look changed.
  void _paint(SceneShot shot) {
    if (_look == shot.look && _style == shot.style) {
      if (recordStats) lastUploadedPaints = 0;
      return;
    }
    _look = shot.look;
    _style = shot.style;
    final scene = shot.scene, style = shot.style, colors = shot.colors;
    final visible = shot.visible, selected = shot.selected, tints = shot.tints;
    final materials = shot.materials;
    final items = scene.items;
    var uploadedPaints = 0;

    void fill(Float32List to, int first, int end, int color, double how) {
      final c = color.toDouble();
      for (var k = first * 2; k < end * 2; k += 2) {
        to[k] = c;
        to[k + 1] = how;
      }
    }

    for (var ci = 0; ci < _chunks.length; ci++) {
      final chunk = _chunks[ci];
      if (_chunkPaintMatches(
        chunk,
        style,
        colors,
        visible,
        selected,
        tints,
        materials,
      )) {
        continue;
      }
      uploadedPaints++;
      final n = chunk.primitives.length, base = chunk.item0;
      final bf = chunk.baseFace, bl = chunk.baseLine;
      final faces = Float32List(chunk.cornerCount * 2);
      final lines = Float32List(chunk.lineCount * 2);
      final visCache = Uint8List(n);
      final selCache = Uint8List(n);
      final tintCache = Int32List(n);
      final isGlass = Uint8List(n);
      final matCache = style.hasMaterials && materials != null
          ? List<CadMaterial?>.filled(n, null)
          : null;

      for (var k = 0; k < n; k++) {
        final i = base + k;
        final v = visible == null ? 1 : visible[i];
        final s = selected == null ? 0 : selected[i];
        final t = tints == null ? -1 : tints[i];
        visCache[k] = v;
        selCache[k] = s;
        tintCache[k] = t;
        final m = matCache == null ? null : (matCache[k] = materials![i]);
        if (v == 0) continue;

        final item = items[i], p = item.primitive;
        final chosen = s != 0;
        int color(bool lit) {
          if (chosen) return colors.selected;
          if (t >= 0) return t;
          if (p.color < 0) return lit ? 0xC0C0C0 : colors.foreground;
          return p.color & 0xFFFFFF;
        }

        if (p is CadSkin) {
          final f0 = item.faces.$1 - bf, f1 = item.faces.$2 - bf;
          final alpha = style.isLit
              ? (p.opacity * 256 * style.faceOpacity) ~/ CadOpacity.opaque
              : 256;
          final own = !chosen && t < 0;
          final mat = own && style.hasMaterials ? m : null;
          // The finish is in front of how solid it is, see face.vert.
          fill(
            faces,
            f0 * 3,
            f1 * 3,
            mat?.color ?? color(true),
            alpha / 256 + 2 * (mat?.finish ?? CadFinish.plain).index,
          );
          if (alpha < 256) isGlass[k] = 1;
        } else if (chunk.areaCorners[k] case (final first, final end)?) {
          fill(faces, first, end, color(false), _alphaOf(p) / 256);
        }

        final l0 = item.lines.$1 - bl, l1 = item.lines.$2 - bl;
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

      chunk
        ..facePaint = _copy(faces)
        ..linePaint = _copy(lines)
        .._paintStyle = style
        .._paintFg = colors.foreground
        .._paintBg = colors.background
        .._paintSel = colors.selected
        .._vis = visCache
        .._sel = selCache
        .._tint = tintCache
        .._mat = matCache
        .._isGlass = isGlass;
    }

    if (recordStats) lastUploadedPaints = uploadedPaints;

    final glassC = <int>[], glassT = <int>[];
    var group = 0;
    void close() {
      _groups[group]
        ..glassChunks = Int32List.fromList(glassC)
        ..glassTris = Int32List.fromList(glassT);
      glassC.clear();
      glassT.clear();
    }

    for (var ci = 0; ci < _chunks.length; ci++) {
      final chunk = _chunks[ci];
      final isGlass = chunk._isGlass!;
      final bf = chunk.baseFace;
      for (var k = 0; k < chunk.primitives.length; k++) {
        final item = items[chunk.item0 + k];
        while (!identical(item.moved, _groups[group].moved)) {
          close();
          group++;
        }
        if (isGlass[k] == 0) continue;
        final f0 = item.faces.$1 - bf, f1 = item.faces.$2 - bf;
        for (var t = f0; t < f1; t++) {
          glassC.add(ci);
          glassT.add(t);
        }
      }
    }
    if (_groups.isNotEmpty) close();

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

  /// The triangles [g.glassChunks]/[g.glassTris] from back to front as seen by
  /// [m], returning the sorted chunk index per triangle and the index buffer.
  (Int32List, gpu.BufferView) _order(_Group g, CadMatrix m) {
    final gc = g.glassChunks, gt = g.glassTris, n = gc.length;
    final z = Float32List(n);
    var low = double.infinity, high = double.negativeInfinity;
    final chunks = _chunks;
    for (var i = 0; i < n; i++) {
      final at = chunks[gc[i]].middles;
      final t = gt[i] * 3;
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
    final sortedChunks = Int32List(n);
    final out = Uint32List(n * 3);
    for (var i = 0; i < n; i++) {
      final slot = starts[step[i]]++;
      sortedChunks[slot] = gc[i];
      final to = slot * 3, t = gt[i] * 3;
      out[to] = t;
      out[to + 1] = t + 1;
      out[to + 2] = t + 2;
    }
    return (sortedChunks, _orders.put(out));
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
          var bound = false;
          for (final s in g.slices) {
            if (s.face0 == s.face1) continue;
            if (!bound) {
              _bindFaces(_viewOf(g.moved), _light, glass: false);
              bound = true;
            }
            final c = of._chunks[s.chunkIndex];
            _bindCorners(c.corners, c.facePaint!, s.face0 * 3, s.face1 * 3);
            pass.draw((s.face1 - s.face0) * 3);
          }
        }
      }
    }
    // A stand-in has no areas.
    of = shapes.first;
    for (final a in of._planes) {
      _depth(gpu.CompareFunction.greaterEqual, write: a.count == 1);
      _blend(a.through);
      if (a.through) pass.setDepthWriteEnable(false);
      _areaFaces(a.moved, a.slices, _Light.none, glass: a.through);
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
      _areaFaces(a.moved, a.slices, _Light.none);
      pass.setColorBlendEquation(gpu.ColorBlendEquation());
    }
    if (style.isLit) {
      _depth(gpu.CompareFunction.greaterEqual, write: false);
      _blend(true);
      for (of in shapes) {
        for (final g in of._groups) {
          if (g.glassTris.isEmpty) continue;
          final m = _viewOf(g.moved);
          final (sortedChunks, indices) = of._order(g, m);
          _bindFaces(m, _light, glass: true);
          final n = sortedChunks.length;
          for (var run = 0; run < n;) {
            final ci = sortedChunks[run];
            var end = run + 1;
            while (end < n && sortedChunks[end] == ci) {
              end++;
            }
            final c = of._chunks[ci];
            _bindCorners(c.corners, c.facePaint!, 0, c.cornerCount);
            pass
              ..bindIndexBuffer(
                gpu.BufferView(
                  indices.buffer,
                  offsetInBytes: run * 12,
                  lengthInBytes: (end - run) * 12,
                ),
                gpu.IndexType.int32,
              )
              ..drawIndexed((end - run) * 3);
            run = end;
          }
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
          var bound = false;
          for (final s in g.slices) {
            if (s.line0 == s.line1) continue;
            if (!bound) {
              _bindLines(_viewOf(g.moved), shot.lineWidth, stroke, sketch);
              bound = true;
            }
            final c = of._chunks[s.chunkIndex];
            pass
              ..bindVertexBuffer(
                _part(c.lines, s.line0, s.line1, _lineSize * 4),
                slot: 1,
              )
              ..bindVertexBuffer(
                _part(c.linePaint!, s.line0, s.line1, 8),
                slot: 2,
              )
              ..draw(6, instanceCount: s.line1 - s.line0);
          }
        }
      }
    }
    of = shapes.first;
    for (final mark in shot.marks) {
      _mark(mark);
    }
  }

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

  void _areaFaces(
    CadMatrix? moved,
    List<_AreaSlice> slices,
    _Light light, {
    bool glass = false,
  }) {
    if (slices.isEmpty) return;
    _bindFaces(_viewOf(moved), light, glass: glass);
    for (final s in slices) {
      if (s.first == s.end) continue;
      final c = of._chunks[s.chunkIndex];
      _bindCorners(c.corners, c.facePaint!, s.first, s.end);
      pass.draw(s.end - s.first);
    }
  }

  void _bindCorners(
    gpu.DeviceBuffer corners,
    gpu.DeviceBuffer paint,
    int first,
    int end,
  ) => pass
    ..bindVertexBuffer(_part(corners, first, end, _cornerSize * 4))
    ..bindVertexBuffer(_part(paint, first, end, 8), slot: 1);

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
