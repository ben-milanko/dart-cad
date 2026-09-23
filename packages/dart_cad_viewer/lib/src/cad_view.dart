import 'package:cad_model/cad_model.dart';
import 'package:flutter/widgets.dart';

/// Displays a [CadDrawing]. Placeholder until the canvas lands.
class CadView extends StatelessWidget {
  const CadView({super.key, required this.drawing});

  final CadDrawing drawing;

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
