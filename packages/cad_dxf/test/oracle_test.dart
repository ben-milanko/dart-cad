@TestOn('vm')
library;

import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

/// Checks the writer's output with external tools, used black-box:
/// ezdxf's auditor and LibreDWG's dxf2dwg (read back with cad_dwg).
/// Each test is skipped when its tool isn't installed.
void main() {
  late Directory tmp;
  late File dxf;
  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('cad_dxf_oracle');
    dxf = File('${tmp.path}/rich.dxf')
      ..writeAsBytesSync(encodeDxf(richDrawing()));
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  bool has(String exe, List<String> args) {
    try {
      return Process.runSync(exe, args).exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  final ezdxf = has('python3', ['-c', 'import ezdxf']);
  final dxf2dwg = has('dxf2dwg', ['--version']);

  test(
    'ezdxf audits the output with no errors or fixes',
    skip: ezdxf ? null : 'python3 with ezdxf not installed',
    () {
      const script = '''
import sys, ezdxf
from ezdxf import recover
doc = ezdxf.readfile(sys.argv[1])
a = doc.audit()
_, r = recover.readfile(sys.argv[1])
print(len(a.errors), len(a.fixes), len(r.errors), len(r.fixes))
print(sorted(l.name for l in doc.layouts))
''';
      final r = Process.runSync('python3', ['-c', script, dxf.path]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      final lines = (r.stdout as String).trim().split('\n');
      expect(lines[0], '0 0 0 0');
      expect(lines[1], "['Model', 'Sheet A', 'Sheet B']");
    },
  );

  test(
    'dxf2dwg converts it to a DWG cad_dwg reads back',
    skip: dxf2dwg ? null : 'LibreDWG dxf2dwg not installed',
    () {
      final dwg = File('${tmp.path}/rich.dwg');
      Process.runSync('dxf2dwg', ['-y', '-o', dwg.path, dxf.path]);
      final d = readDwg(dwg.readAsBytesSync());
      final original = richDrawing();
      expect(d.layouts.map((l) => l.name), ['Sheet A', 'Sheet B']);
      expect(_counts(d.modelSpace), _counts(original.modelSpace));
      expect(d.layers.keys.toSet(), containsAll(original.layers.keys));
    },
  );
}

Map<String, int> _counts(List<CadEntity> es) {
  final m = <String, int>{};
  for (final e in es) {
    m.update(e.runtimeType.toString(), (v) => v + 1, ifAbsent: () => 1);
  }
  return m;
}
