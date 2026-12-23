import 'package:cad_model/cad_model.dart';

import 'drawing_assembly.dart';
import 'model_view.dart';
import 'part_source.dart';

/// The blocks of [d] whose designs know the block [from] by its name, as they
/// are once that is [to]: views of the model that show it, and what keeps the
/// parts that are fitted together. To put in the drawing in the same step.
List<CadBlock> designsNaming(CadDrawing d, String from, String to) {
  final old = from.toUpperCase();
  return [
    ?DrawingAssembly.of(d).renaming(from, to),
    for (final (block, source) in partsOf(d))
      if (ModelView.decode(block.source) case ModelView(:final shows)
          when shows.any((p) => p.block.toUpperCase() == old))
        block.copyWith(
          source: source
              .copyWith(
                data: {
                  ...source.data,
                  'shows': [
                    for (final p in shows)
                      {
                        ...p.toJson(),
                        if (p.block.toUpperCase() == old) 'block': to,
                      },
                  ],
                },
              )
              .encode(),
        ),
  ];
}
