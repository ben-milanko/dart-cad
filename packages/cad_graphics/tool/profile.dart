import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Headless CPU profile of `tool/bench.dart ARGS`: runs it under the VM
/// service, then prints the hottest functions (self and inclusive).
Future<void> main(List<String> args) async {
  final proc = await Process.start(Platform.resolvedExecutable, [
    '--observe=0',
    '--pause-isolates-on-exit',
    '--profile-period=200',
    '--sample-buffer-duration=600',
    'tool/bench.dart',
    ...args,
  ]);
  final uri = Completer<String>();
  proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((
    l,
  ) {
    final m = RegExp(r'(http://\S+)').firstMatch(l);
    if (m != null && !uri.isCompleted) {
      uri.complete(m.group(1)!);
    } else {
      stdout.writeln(l);
    }
  });
  proc.stderr.drain<void>();
  var ws = (await uri.future).replaceFirst('http', 'ws');
  if (!ws.endsWith('/')) ws += '/';
  final svc = await vmServiceConnectUri('${ws}ws');
  await svc.streamListen(EventStreams.kDebug);
  final done = Completer<String>();
  svc.onDebugEvent.listen((e) {
    if (e.kind == EventKind.kPauseExit && !done.isCompleted) {
      done.complete(e.isolate!.id!);
    }
  });
  // It may already be paused.
  final vm = await svc.getVM();
  for (final i in vm.isolates!) {
    final iso = await svc.getIsolate(i.id!);
    if (iso.pauseEvent?.kind == EventKind.kPauseExit && !done.isCompleted) {
      done.complete(i.id!);
    }
  }
  final id = await done.future;
  final samples = await svc.getCpuSamples(id, 0, 1 << 62);
  final fns = samples.functions!;
  String name(int i) {
    final f = fns[i].function;
    var n = '?';
    String? owner;
    if (f is FuncRef) {
      n = f.name ?? '?';
      final o = f.owner;
      if (o is ClassRef) owner = o.name;
      if (o is FuncRef) owner = o.name;
    } else if (f is NativeFunction) {
      n = 'native ${f.name}';
    }
    final lib = fns[i].resolvedUrl ?? '';
    final short = lib.split('/').last;
    return '${owner != null ? '$owner.' : ''}$n ($short)';
  }

  final self = <int, int>{}, incl = <int, int>{};
  final total = samples.samples!.length;
  for (final s in samples.samples!) {
    final stack = s.stack!;
    if (stack.isEmpty) continue;
    self[stack.first] = (self[stack.first] ?? 0) + 1;
    for (final f in stack.toSet()) {
      incl[f] = (incl[f] ?? 0) + 1;
    }
  }
  void top(String title, Map<int, int> m, int n) {
    print('\n$title ($total samples)');
    final es = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in es.take(n)) {
      print(
        '${(100 * e.value / total).toStringAsFixed(1).padLeft(5)}%  '
        '${name(e.key)}',
      );
    }
  }

  top('self', self, 40);
  top('inclusive', incl, 40);
  await svc.resume(id);
  await svc.dispose();
  await proc.exitCode;
}
