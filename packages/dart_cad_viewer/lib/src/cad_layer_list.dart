import 'package:cad_model/cad_model.dart';
import 'package:material_ui/material_ui.dart';

import 'cad_view_controller.dart';

/// Checkbox list of the layers used by the current space.
class CadLayerList extends StatelessWidget {
  const CadLayerList({super.key, required this.controller});

  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final layers = controller.layers;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Text('Layers (${layers.length})',
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  TextButton(
                      onPressed: () => controller.setAllLayersVisible(true),
                      child: const Text('All')),
                  TextButton(
                      onPressed: () => controller.setAllLayersVisible(false),
                      child: const Text('None')),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: layers.length,
                itemBuilder: (context, i) {
                  final name = layers[i];
                  final layer = controller.drawing.layer(name);
                  final rgb = layer?.color.rgb ?? 0xFFFFFF;
                  return CheckboxListTile(
                    dense: true,
                    value: controller.isLayerVisible(name),
                    onChanged: (v) =>
                        controller.setLayerVisible(name, v ?? true),
                    title: Text(name, overflow: TextOverflow.ellipsis),
                    secondary: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Color(0xFF000000 | rgb),
                        border: Border.all(color: Colors.black26),
                      ),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Convenience for [CadLayer] colours in UI.
extension CadLayerColor on CadLayer {
  Color get uiColor => Color(0xFF000000 | (color.rgb ?? 0xFFFFFF));
}
