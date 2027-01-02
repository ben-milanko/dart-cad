import 'dart:typed_data';

import 'bit_reader.dart';
import 'dwg_file.dart';

/// The payload of an AcDb:Header section: what follows the sentinel and
/// the size, without the CRC. Null when the size doesn't fit [section].
Uint8List? headerVarsOf(Uint8List? section, {required bool extraSizeWord}) {
  if (section == null || section.length <= 20) return null;
  final size = ByteData.sublistView(section).getUint32(16, Endian.little);
  final start = extraSizeWord ? 24 : 20;
  if (start + size > section.length) return null;
  return Uint8List.sublistView(section, start, start + size);
}

/// The header variables (spec chapter 9) the model has a place for.
class DwgHeaderVars {
  double ltScale = 1;

  /// Bit offset of the four trailing R2000 shorts, when present.
  int? r2000Tail;

  /// `$INSUNITS`, or null before R2000 or when it could not be read.
  int? insUnits;

  /// Why reading stopped early, or null when it didn't.
  String? problem;
}

/// The first header variable, unknown but the same in every file.
const _marker = 412148564080.0;

/// Reads [DwgFile.headerVars].
///
/// Nothing in the section gives a variable's position, so every one before
/// INSUNITS has to be stepped over, and a single wrong bit turns the rest
/// into noise. Values are therefore checked for plausibility: a wrong unit
/// is worse than none.
DwgHeaderVars readHeaderVars(Uint8List bytes, DwgVersion version) {
  final out = DwgHeaderVars();
  try {
    _HeaderWalker(BitReader(bytes), version).read(out);
  } on DwgFormatException catch (e) {
    out.problem = e.message;
  }
  return out;
}

class _HeaderWalker {
  _HeaderWalker(this.r, this.v);
  final BitReader r;
  final DwgVersion v;

  void _bits(int n) => r.readBits(n);

  void _bs(int n) {
    for (var i = 0; i < n; i++) {
      r.readBS();
    }
  }

  void _bl(int n) {
    for (var i = 0; i < n; i++) {
      r.readBL();
    }
  }

  void _bd(int n) {
    for (var i = 0; i < n; i++) {
      r.readBD();
    }
  }

  /// Text; from R2007 it is in a string stream of its own.
  void _tv(int n) {
    if (v.isR2007Plus) return;
    for (var i = 0; i < n; i++) {
      r.readT();
    }
  }

  /// Handles; from R2007 they are in a handle stream of their own.
  void _h(int n) {
    if (v.isR2007Plus) return;
    for (var i = 0; i < n; i++) {
      r.readHandle();
    }
  }

  void _cmc(int n) {
    for (var i = 0; i < n; i++) {
      r.readBS();
      if (!v.isR2004Plus) continue;
      r.readBL();
      final names = r.readRC();
      if (names & 1 != 0) _tv(1);
      if (names & 2 != 0) _tv(1);
    }
  }

  /// Moves past the size words and the first variable.
  void _start() {
    // The spec gives the size in bits for R2007 only, but AcDb:Classes has
    // one in every later release too, so take whichever fits the marker.
    for (final at in [if (v.isR2007Plus) 32, if (v != DwgVersion.r2007) 0]) {
      r.bitPosition = at;
      try {
        if (v.isR2013Plus) r.readBLL(); // REQUIREDVERSIONS
        if (r.readBD() == _marker) return;
      } on DwgFormatException {
        // Try the next layout.
      }
    }
    throw DwgFormatException('no known first variable');
  }

  void read(DwgHeaderVars out) {
    final r13 = v.isR13R14;
    _start();
    _bd(3);
    _tv(4);
    _bl(2);
    if (r13) _bs(1);
    if (!v.isR2004Plus) _h(1); // current viewport
    _bits(2); // DIMASO, DIMSHO
    if (r13) _bits(1); // DIMSAV
    _bits(7); // PLINEGEN .. LIMCHECK
    if (r13) _bits(1); // BLIPMODE
    if (v.isR2004Plus) _bits(1);
    _bits(4); // USRTIMER .. SPLFRAME
    if (r13) _bits(2); // ATTREQ, ATTDIA
    _bits(2); // MIRRTEXT, WORLDVIEW
    if (r13) _bits(1); // WIREFRAME
    _bits(3); // TILEMODE, PLIMCHECK, VISRETAIN
    if (r13) _bits(1); // DELOBJ
    _bits(2); // DISPSILH, PELLIPSE
    _bs(1); // PROXYGRAPHICS
    if (r13) _bs(1); // DRAGMODE
    _bs(5); // TREEDEPTH .. AUPREC
    if (r13) _bs(1); // OSMODE
    _bs(1); // ATTMODE
    if (r13) _bs(1); // COORDS
    _bs(1); // PDMODE
    if (r13) _bs(1); // PICKSTYLE
    if (v.isR2004Plus) _bl(3);
    _bs(19); // USERI1-5, SPLINESEGS .. TEXTQLTY

    final ltScale = r.readBD();
    // NaN fails this too.
    if (!(ltScale > 1e-9 && ltScale < 1e9)) {
      throw DwgFormatException('implausible LTSCALE $ltScale');
    }
    out.ltScale = ltScale;
    if (r13) return; // INSUNITS came with R2000

    _bd(20); // TEXTSIZE .. CELTSCALE
    _tv(1); // MENUNAME
    _bl(4); // TDCREATE, TDUPDATE
    if (v.isR2004Plus) _bl(3);
    _bl(4); // TDINDWG, TDUSRTIMER
    _cmc(1); // CECOLOR
    // HANDSEED sits among the data even where other handles don't.
    r.readHandle();
    _h(5); // CLAYER .. CMLSTYLE (CMATERIAL is R2007+)
    _bd(1); // PSVPSCALE
    for (var space = 0; space < 2; space++) {
      _bd(9); // INSBASE, EXTMIN, EXTMAX
      r.read2RD(); // LIMMIN
      r.read2RD(); // LIMMAX
      _bd(10); // ELEVATION, UCSORG, UCSXDIR, UCSYDIR
      _h(2); // UCSNAME, UCSORTHOREF
      _bs(1); // UCSORTHOVIEW
      _h(1); // UCSBASE
      _bd(18); // UCSORGTOP .. UCSORGBACK
    }
    _dimensionVars();
    _h(v.isR2004Plus ? 12 : 13); // control objects and dictionaries
    _bs(2); // TSTACKALIGN, TSTACKSIZE
    _tv(2); // HYPERLINKBASE, STYLESHEET
    _h(v.isR2004Plus ? 5 : 3); // dictionaries

    final flags = r.readBL();
    final insUnits = r.readBS();
    final plotStyleType = r.readBS(); // CEPSNTYPE
    if (flags < 0 ||
        flags > 0xFFFF ||
        insUnits < 0 ||
        insUnits > 24 ||
        plotStyleType < 0 ||
        plotStyleType > 3) {
      throw DwgFormatException(
        'implausible INSUNITS $insUnits (flags $flags, CEPSNTYPE '
        '$plotStyleType)',
      );
    }
    out.insUnits = insUnits;
    if (v == DwgVersion.r2000 && r.bitsRemaining >= 8) {
      if (plotStyleType == 3) _h(1);
      _tv(2); // fingerprint and version GUIDs
      _h(5); // paper, model, ByLayer, ByBlock, Continuous
      out.r2000Tail = r.bitPosition;
    }
  }

  /// DIMPOST to DIMLWE, R2000 and later.
  void _dimensionVars() {
    final r2007 = v.isR2007Plus, r2010 = v.isR2010Plus;
    _tv(2); // DIMPOST, DIMAPOST
    _bd(9); // DIMSCALE .. DIMTM
    if (r2007) {
      _bd(2); // DIMFXL, DIMJOGANG
      _bs(1); // DIMTFILL
      _cmc(1); // DIMTFILLCLR
    }
    _bits(6); // DIMTOL .. DIMSE2
    _bs(3); // DIMTAD, DIMZIN, DIMAZIN
    if (r2007) _bs(1); // DIMARCSYM
    _bd(8); // DIMTXT .. DIMGAP
    _bd(1); // DIMALTRND
    _bits(1); // DIMALT
    _bs(1); // DIMALTD
    _bits(4); // DIMTOFL .. DIMSOXD
    _cmc(3); // DIMCLRD, DIMCLRE, DIMCLRT
    _bs(11); // DIMADEC .. DIMJUST
    _bits(2); // DIMSD1, DIMSD2
    _bs(4); // DIMTOLJ .. DIMALTTZ
    _bits(1); // DIMUPT
    _bs(1); // DIMATFIT
    if (r2007) _bits(1); // DIMFXLON
    if (r2010) {
      _bits(1); // DIMTXTDIRECTION
      _bd(1); // DIMALTMZF
      _tv(1); // DIMALTMZS
      _bd(1); // DIMMZF
      _tv(1); // DIMMZS
    }
    _h(5); // DIMTXSTY .. DIMBLK2 (three linetypes more in R2007+)
    _bs(2); // DIMLWD, DIMLWE
  }
}
