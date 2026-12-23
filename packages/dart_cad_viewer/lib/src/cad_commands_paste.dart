part of 'cad_commands.dart';

/// COPYCLIP, CUTCLIP and COPYBASE: put the selection on the clipboard, with
/// [askBase] held by a point chosen first.
class CopyClipCommand extends _SelectionCommand {
  CopyClipCommand(super.c, {this.cut = false, this.askBase = false});

  final bool cut, askBase;

  @override
  String get name => cut
      ? 'CUTCLIP'
      : askBase
      ? 'COPYBASE'
      : 'COPYCLIP';

  @override
  String get selectedPrompt => s.promptBasePoint;

  @override
  double? get restHeight => askBase ? 0 : null;

  void _copy([CadVec3? base]) {
    c.clipboard.value = CadClipboard(c.drawing, c.selection, base: base);
    if (cut) c.eraseSelection(label: s.commandCut);
    finish();
  }

  @override
  void begin() {
    if (!askBase) _copy();
  }

  @override
  void point(Offset p) => _copy(CadVec3(p.dx, p.dy, c.height));
}

/// PASTECLIP: what is on the clipboard follows the pointer until a click
/// places it. PASTEORIG puts it where it was copied from.
class PasteCommand extends CadCommand {
  PasteCommand(super.c, {this.original = false})
    : _clip = c.clipboard.value,
      ghost = original || c.clipboard.value == null
          ? null
          : CadGhost.of(c.clipboard.value!, c.drawing);

  final bool original;
  final CadClipboard? _clip;

  @override
  final CadGhost? ghost;

  double _turn = 0;
  bool _typingTurn = false;

  /// What of it goes to the pointer.
  late final CadVec3 _base = _clip?.base ?? ghost?.corner ?? CadVec3.zero;

  @override
  String get name => original ? 'PASTEORIG' : 'PASTECLIP';

  @override
  String get prompt =>
      _typingTurn ? s.promptRotationAngle : s.promptInsertionPoint;

  @override
  List<String> get keywords =>
      _typingTurn ? const [] : const ['Rotate', 'Original'];

  /// Over nothing it stays as high as it was.
  @override
  double? get restHeight => _base.z;

  @override
  void started() {
    if (_clip == null) {
      c.note(s.noteClipboardEmpty);
      finish();
    } else if (original) {
      _place(CadMatrix.identity);
    }
  }

  void _place(CadMatrix m) {
    c.paste(_clip!, m, label: s.commandPaste);
    finish();
  }

  @override
  CadMatrix ghostMatrix(Offset cursor, double height) =>
      CadMatrix.translation(cursor.dx, cursor.dy, height) *
      CadMatrix.rotationZ(_turn) *
      CadMatrix.translation(-_base.x, -_base.y, -_base.z);

  @override
  void point(Offset p) {
    if (_typingTurn) return;
    _place(ghostMatrix(p, c.height));
  }

  @override
  bool keyword(String k) {
    switch (k) {
      case 'R':
        _typingTurn = true;
      case 'O':
        _place(CadMatrix.identity);
      default:
        return false;
    }
    return true;
  }

  @override
  bool value(double v) {
    if (!_typingTurn) return false;
    _turn = v * math.pi / 180;
    _typingTurn = false;
    return true;
  }

  @override
  void enter() => _typingTurn ? _typingTurn = false : finish();
}
