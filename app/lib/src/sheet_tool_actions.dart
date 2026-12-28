import 'package:cad_solid/cad_solid.dart';

import 'sheet_metal_model.dart';
import 'sheet_toolbar.dart';

/// What the tools do to a part, wherever it is being edited.
extension SheetToolActions on SheetMetalModel {
  /// Uses a [tool] that needs no edge. False for one that isn't about the
  /// shape of the part, which is for the window to do.
  bool use(SheetTool tool) {
    switch (tool) {
      case SheetTool.stiffener:
        addStiffener();
      case SheetTool.corners:
        closeCorners();
      case SheetTool.roundHole:
        addHole(round: true);
      case SheetTool.rectangularHole:
        addHole(round: false);
      case SheetTool.roundStamp:
        addStamp(round: true);
      case SheetTool.rectangularStamp:
        addStamp(round: false);
      case SheetTool.louvre:
        addLouvre();
      case SheetTool.bead:
        addBead();
      default:
        return false;
    }
    return true;
  }

  /// Uses a [tool] that goes on an edge on [e].
  void useOn(SheetTool tool, SheetEdge e) {
    switch (tool) {
      case SheetTool.hem:
        addHem(e.path, e.edge, along: e);
      case SheetTool.jog:
        addJog(e.path, e.edge);
      case SheetTool.addEdge:
        bendAlso(e);
      case SheetTool.bend:
        addBend(e.path, e.edge);
      default:
        addFlange(e.path, e.edge, along: e);
    }
  }

  /// Selects the flange that [e] is on, or else the one growing from it.
  void selectAt(SheetEdge e) {
    final on = e.path.isNotEmpty
        ? e.path
        : [part.flanges.indexWhere((f) => f.edge == e.edge)];
    if (on.first >= 0) selected = on;
  }
}
