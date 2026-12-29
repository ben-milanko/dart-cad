// Frames the raw app captures into App Store / Play Store marketing
// screenshots: each capture sits on the DartCAD blueprint gradient with a
// localized headline and subtitle, rounded corners and a soft shadow, at
// the exact store size.
//
// The composition is one SVG per shot (gradient, grid, text, and the
// capture embedded as a base64 <image>), rendered to PNG by rsvg-convert.
//
//   fvm dart tool/compose_marketing.dart                 # every platform, English
//   fvm dart tool/compose_marketing.dart --locales all   # + every caption locale
//   fvm dart tool/compose_marketing.dart --locales all --output output/shots
//   fvm dart tool/compose_marketing.dart --platforms ios,macos --locales de,ja
//
// Reads  doc/screenshots/app/<platform>/NN-name.png (and, when present,
//        doc/screenshots/app/<platform>/<locale>/NN-name.png: a capture
//        of the localized UI; otherwise the English UI capture is reused)
//        doc/screenshots/captions/<locale>.json
// Writes doc/marketing/app/<platform>/NN-name.png          (English)
//        doc/marketing/app/<platform>/<locale>/NN-name.png (other locales)
//
// Requires rsvg-convert (brew install librsvg). Run on macOS for the
// intended fonts (Helvetica Neue plus the system CJK, Arabic, Thai and
// Devanagari faces); elsewhere fontconfig substitutes.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Store canvas per platform: size and whether it is portrait.
const _canvases = <String, (int, int)>{
  'ios': (1320, 2868), // App Store iPhone 6.9"
  'ipad': (2064, 2752), // App Store iPad 13"
  'macos': (2880, 1800), // Mac App Store
  'android': (1080, 1920), // Google Play phone
};

/// Font stacks: Latin first, then the script the locale needs, with the
/// regional CJK face first so Han characters take the local forms.
String _fonts(String locale) {
  const latin = "'Helvetica Neue', Helvetica, Arial";
  final script = switch (locale) {
    'ja' => "'Hiragino Sans', 'Hiragino Kaku Gothic ProN', 'Noto Sans CJK JP'",
    'ko' => "'Apple SD Gothic Neo', 'Noto Sans CJK KR'",
    'zh' => "'PingFang SC', 'Noto Sans CJK SC'",
    'zh_Hant' => "'PingFang TC', 'Noto Sans CJK TC'",
    'ar' => "'Geeza Pro', 'Noto Sans Arabic'",
    'th' => "Thonburi, 'Noto Sans Thai'",
    'hi' => "'Kohinoor Devanagari', 'Noto Sans Devanagari'",
    _ => '',
  };
  return [latin, if (script.isNotEmpty) script, 'sans-serif'].join(', ');
}

/// Rough advance of [s] in ems, to shrink lines that would overflow.
double _ems(String s) {
  var w = 0.0;
  for (final r in s.runes) {
    if (r >= 0x1100 &&
        (r <= 0x11FF ||
            (r >= 0x2E80 && r <= 0xD7AF) ||
            (r >= 0xF900 && r <= 0xFAFF) ||
            (r >= 0xFF00 && r <= 0xFFEF))) {
      w += 1.0; // CJK and Hangul are full width
    } else if (r == 0x20) {
      w += 0.28;
    } else if ('ilI.,:;|!\'1'.contains(String.fromCharCode(r))) {
      w += 0.3;
    } else if ('MWmw'.contains(String.fromCharCode(r))) {
      w += 0.85;
    } else if (r >= 0x41 && r <= 0x5A) {
      w += 0.66;
    } else {
      w += 0.56;
    }
  }
  return w;
}

Future<void> main(List<String> argv) async {
  final args = _parseArgs(argv);
  final root = _repoRoot();
  final rawRoot = '$root/doc/screenshots/app';
  final outRoot = args['output'] ?? '$root/doc/marketing/app';
  final captionsDir = '$root/doc/screenshots/captions';

  final platforms = (args['platforms'] ?? _canvases.keys.join(','))
      .split(',')
      .where(_canvases.containsKey)
      .toList();
  var locales = (args['locales'] ?? 'en').split(',');
  if (locales.contains('all')) {
    locales = [
      'en',
      for (final f in Directory(captionsDir).listSync().whereType<File>())
        if (f.path.endsWith('.json') && !f.path.endsWith('/en.json'))
          f.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort((a, b) => a == 'en' ? -1 : (b == 'en' ? 1 : a.compareTo(b)));
  }

  final probe = await Process.run('rsvg-convert', [
    '--version',
  ]).catchError((_) => ProcessResult(0, 127, '', ''));
  if (probe.exitCode != 0) {
    stderr.writeln('rsvg-convert not found (brew install librsvg).');
    exit(1);
  }

  final english = _captions(captionsDir, 'en', null);
  var made = 0;
  for (final platform in platforms) {
    final (w, h) = _canvases[platform]!;
    final rawDir = Directory('$rawRoot/$platform');
    if (!rawDir.existsSync()) {
      stderr.writeln('[compose] no captures in ${rawDir.path}; skipped');
      continue;
    }
    final shots =
        rawDir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.png'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final locale in locales) {
      final captions = _captions(captionsDir, locale, english);
      final outDir = Directory(
        locale == 'en' ? '$outRoot/$platform' : '$outRoot/$platform/$locale',
      )..createSync(recursive: true);
      for (final shot in shots) {
        final name = shot.uri.pathSegments.last;
        final base = name.replaceAll('.png', '');
        final localized = File('${rawDir.path}/$locale/$name');
        final source = locale != 'en' && localized.existsSync()
            ? localized
            : shot;
        final (head, sub) = captions['app/$base'] ?? (base, '');
        final svg = _svg(
          shot: source.readAsBytesSync(),
          width: w,
          height: h,
          headline: head,
          subtitle: sub,
          fonts: _fonts(locale),
          rtl: locale == 'ar',
        );
        final tmp = File('${outDir.path}/.$base.svg')..writeAsStringSync(svg);
        final out = '${outDir.path}/$name';
        final r = await Process.run('rsvg-convert', [
          '-w', '$w', '-h', '$h', '-b', '#081733', '-o', out, tmp.path, //
        ]);
        tmp.deleteSync();
        if (r.exitCode != 0) {
          stderr.writeln('[compose] $out failed: ${r.stderr}');
        } else {
          made++;
        }
      }
      stdout.writeln('[compose] $platform/$locale → ${outDir.path}');
    }
  }
  stdout.writeln('[compose] $made image(s)');
  if (made == 0) exit(1);
}

/// One marketing shot as SVG.
String _svg({
  required List<int> shot,
  required int width,
  required int height,
  required String headline,
  required String subtitle,
  required String fonts,
  required bool rtl,
}) {
  final (sw, sh) = _pngSize(shot);
  final w = width.toDouble(), h = height.toDouble();
  final portrait = h > w;

  // Type scales with the canvas: portrait keys off width, landscape height.
  final unit = portrait ? w : h;
  var headSize = unit * (portrait ? 0.072 : 0.062);
  var subSize = unit * (portrait ? 0.040 : 0.032);
  final maxText = w * (portrait ? 0.88 : 0.80);
  // Shrink to fit rather than overflow (long German or Russian words).
  headSize = min(headSize, maxText / max(_ems(headline), 1));
  final subLines = subtitle.split('\n').where((l) => l.isNotEmpty).toList();
  for (final l in subLines) {
    subSize = min(subSize, maxText / max(_ems(l), 1));
  }

  final headY = h * (portrait ? 0.075 : 0.115);
  final ruleY = headY + headSize * 0.42;
  final subY = ruleY + subSize * 1.55;
  final textBottom = subY + subSize * 1.25 * (subLines.length - 1);
  final contentTop = textBottom + unit * (portrait ? 0.06 : 0.05);
  final contentBottom = h * (portrait ? 1.04 : 0.96);
  final side = w * (portrait ? 0.08 : 0.10);

  final boxW = w - side * 2, boxH = contentBottom - contentTop;
  final scale = min(boxW / sw, boxH / sh);
  final dw = sw * scale, dh = sh * scale;
  final dx = (w - dw) / 2;
  // Portrait devices hang off the bottom edge; landscape windows centre.
  final dy = portrait ? contentTop : contentTop + (boxH - dh) / 2;
  final radius = unit * (portrait ? 0.05 : 0.018);
  final blur = unit * 0.014;

  // A faint blueprint grid behind everything.
  final step = unit / 18;
  final grid = StringBuffer();
  for (var x = step; x < w; x += step) {
    grid.write('M${x.toStringAsFixed(1)} 0V$h');
  }
  for (var y = step; y < h; y += step) {
    grid.write('M0 ${y.toStringAsFixed(1)}H$w');
  }

  final dir = rtl ? ' direction="rtl"' : '';
  final spans = [
    for (var i = 0; i < subLines.length; i++)
      '<tspan x="${w / 2}" ${i == 0 ? 'y="$subY"' : 'dy="${subSize * 1.25}"'}>'
          '${_esc(subLines[i])}</tspan>',
  ].join();
  final ruleW = unit * (portrait ? 0.14 : 0.08);

  return '''
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
     width="$width" height="$height" viewBox="0 0 $width $height">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0.6" y2="1">
      <stop offset="0" stop-color="#0E2550"/>
      <stop offset="0.55" stop-color="#123A86"/>
      <stop offset="1" stop-color="#2F6FDE"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.5" cy="0" r="0.8">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.12"/>
      <stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
    </radialGradient>
    <clipPath id="clip">
      <rect x="$dx" y="$dy" width="$dw" height="$dh" rx="$radius"/>
    </clipPath>
    <filter id="soft" x="-20%" y="-20%" width="140%" height="140%">
      <feGaussianBlur stdDeviation="$blur"/>
    </filter>
  </defs>
  <rect width="$width" height="$height" fill="url(#bg)"/>
  <path d="$grid" stroke="#FFFFFF" stroke-opacity="0.045" stroke-width="${unit / 900}" fill="none"/>
  <rect width="$width" height="$height" fill="url(#glow)"/>

  <text x="${w / 2}" y="$headY" fill="#FFFFFF" text-anchor="middle"$dir
        font-family="$fonts" font-weight="700" font-size="$headSize">${_esc(headline)}</text>
  <rect x="${w / 2 - ruleW / 2}" y="$ruleY" width="$ruleW" height="${unit * 0.006}"
        rx="${unit * 0.003}" fill="#FFB020"/>
  <text fill="#FFFFFF" fill-opacity="0.85" text-anchor="middle"$dir
        font-family="$fonts" font-size="$subSize">$spans</text>

  <rect x="$dx" y="${dy + h * 0.01}" width="$dw" height="$dh" rx="$radius"
        fill="#000000" fill-opacity="0.45" filter="url(#soft)"/>
  <image x="$dx" y="$dy" width="$dw" height="$dh" clip-path="url(#clip)"
         preserveAspectRatio="none"
         xlink:href="data:image/png;base64,${base64Encode(shot)}"/>
  <rect x="$dx" y="$dy" width="$dw" height="$dh" rx="$radius" fill="none"
        stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="${unit / 400}"/>
</svg>''';
}

/// Headline and subtitle per key: [fallback] (English) overlaid with the
/// locale's file, so a missing key keeps its English text.
Map<String, (String, String)> _captions(
  String dir,
  String locale,
  Map<String, (String, String)>? fallback,
) {
  final out = Map<String, (String, String)>.of(fallback ?? const {});
  final file = File('$dir/$locale.json');
  if (!file.existsSync()) {
    stderr.writeln('[compose] no ${file.path}; using English captions');
    return out;
  }
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  (data['captions'] as Map<String, dynamic>).forEach((key, value) {
    final m = value as Map<String, dynamic>;
    out[key] = (
      m['headline'] as String? ?? out[key]?.$1 ?? '',
      m['subtitle'] as String? ?? out[key]?.$2 ?? '',
    );
  });
  return out;
}

(int, int) _pngSize(List<int> b) {
  int u32(int o) =>
      (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
  return (u32(16), u32(20));
}

String _esc(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

String _repoRoot() {
  var dir = File.fromUri(Platform.script).parent;
  while (!(Directory('${dir.path}/app').existsSync() &&
          Directory('${dir.path}/packages').existsSync()) &&
      dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  return dir.path;
}

Map<String, String> _parseArgs(List<String> argv) {
  final out = <String, String>{};
  for (var i = 0; i < argv.length; i++) {
    if (!argv[i].startsWith('--')) continue;
    final key = argv[i].substring(2);
    out[key] = i + 1 < argv.length && !argv[i + 1].startsWith('--')
        ? argv[++i]
        : 'true';
  }
  return out;
}
