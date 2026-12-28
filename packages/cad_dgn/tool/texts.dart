import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_model/cad_model.dart';

/// Lists the texts and block inserts of each space of a DGN file.
void main(List<String> args) {
  final d = readDgn(File(args[0]).readAsBytesSync());
  void dump(String space, List<CadEntity> entities) {
    for (final e in entities) {
      if (e is CadText) {
        print(
          '$space ${e.props.layer} '
          '${e.position.x.toStringAsFixed(2)},'
          '${e.position.y.toStringAsFixed(2)} '
          'h=${e.height.toStringAsFixed(2)} "${e.text}"',
        );
      } else if (e is CadInsert) {
        print(
          '$space INSERT ${e.block} '
          '${e.position.x.toStringAsFixed(3)},'
          '${e.position.y.toStringAsFixed(3)} '
          's=${e.scale.x} r=${e.rotation} clip=${e.clip.length}',
        );
      }
    }
  }

  dump('model', d.modelSpace);
  for (final l in d.layouts) {
    dump(l.name, d.blocks[l.block]!.entities);
  }
}
