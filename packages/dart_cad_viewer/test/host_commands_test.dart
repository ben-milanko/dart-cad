import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the host app can add commands, in editable drawings only', () {
    var runs = 0;
    final c = CadViewController(CadDrawing());
    c.hostCommands['PART'] = () => runs++;
    c.runCommand('LINE');
    expect(c.runCommand('part'), isTrue);
    expect(runs, 1);
    expect(c.lastCommand, 'PART');
    expect(c.runCommand('NOSUCH'), isFalse);

    final fixed = CadViewController(CadDrawing(), editable: false);
    fixed.hostCommands['PART'] = () => runs++;
    expect(fixed.runCommand('PART'), isFalse);
    expect(runs, 1);
  });
}
