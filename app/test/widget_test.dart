import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts on the open prompt', (tester) async {
    await tester.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
    expect(find.text('Open drawing'), findsOneWidget);
    expect(find.textContaining('DWG, DXF and DGN'), findsOneWidget);
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('lists and removes recent files', (tester) async {
    final recents = RecentFiles.memory([
      '/Users/x/a/site.dwg',
      '/Users/x/b/plan.dgn',
    ]);
    await tester.pumpWidget(DartCadApp(recents: recents));
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('site.dwg'), findsOneWidget);
    expect(find.text('~/a'), findsOneWidget);
    final remove = find.byTooltip('Remove from list').first;
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pump();
    expect(find.text('site.dwg'), findsNothing);
    expect(recents.paths, ['/Users/x/b/plan.dgn']);
  });

  test('recent list keeps the newest first without duplicates', () {
    final r = RecentFiles.memory();
    for (final p in ['a', 'b', 'a', 'c']) {
      r.add(p);
    }
    expect(r.paths, ['c', 'a', 'b']);
    for (var i = 0; i < 20; i++) {
      r.add('$i');
    }
    expect(r.paths.length, RecentFiles.maxEntries);
  });

  test('path labels', () {
    expect(baseName(r'C:\dwg\a.dwg'), 'a.dwg');
    expect(parentLabel('/home/u/x/a.dgn'), '~/x');
  });
}
