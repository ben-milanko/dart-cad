/// Writes AcDb:Header variables (spec chapter 9) up to FINGERPRINTGUID.
library;

import 'dart:typed_data';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_model/cad_model.dart';

import 'dwg_writer.dart';

/// The variables in file order: the releases that have them, then their
/// types. `*` repeats. The variables tests set are named instead.
const _fields = [
  ('all', 'MARKER BD*3 TV*4 BL*2'),
  ('r13', 'BS'),
  ('-r2000', 'H'), // current viewport
  ('all', 'B*2'), // DIMASO DIMSHO
  ('r13', 'B'), // DIMSAV
  ('all', 'B*7'), // PLINEGEN ORTHOMODE REGENMODE FILLMODE QTEXTMODE ...
  ('r13', 'B'), // BLIPMODE
  ('r2004+', 'B'),
  ('all', 'B*4'), // USRTIMER SKPOLY ANGDIR SPLFRAME
  ('r13', 'B*2'), // ATTREQ ATTDIA
  ('all', 'B*2'), // MIRRTEXT WORLDVIEW
  ('r13', 'B'), // WIREFRAME
  ('all', 'B*3'), // TILEMODE PLIMCHECK VISRETAIN
  ('r13', 'B'), // DELOBJ
  ('all', 'B*2 BS'), // DISPSILH PELLIPSE PROXYGRAPHICS
  ('r13', 'BS'), // DRAGMODE
  ('all', 'BS*5'), // TREEDEPTH LUNITS LUPREC AUNITS AUPREC
  ('r13', 'BS'), // OSMODE
  ('all', 'BS'), // ATTMODE
  ('r13', 'BS'), // COORDS
  ('all', 'BS'), // PDMODE
  ('r13', 'BS'), // PICKSTYLE
  ('r2004+', 'BL*3'),
  ('all', 'BS*5 BS*14'), // USERI1-5, SPLINESEGS to TEXTQLTY
  ('all', 'LTSCALE BD*8 BD*5 BD*4 BD*3'), // ... USERR, CHAMFER, CELTSCALE
  ('-r2004', 'TV'), // MENUNAME
  ('all', 'BL*4'), // TDCREATE TDUPDATE
  ('r2004+', 'BL*3'),
  ('all', 'BL*4 CMC SEED H*3'), // TDINDWG TDUSRTIMER CECOLOR HANDSEED ...
  ('r2007+', 'H'), // CMATERIAL
  ('all', 'H*2'), // DIMSTYLE CMLSTYLE
  ('r2000+', 'BD'), // PSVPSCALE
  ('all', 'BD3*3 RD*4 BD BD3*3 H'), // paper space
  ('r2000+', 'H BS H BD3*6'),
  ('all', 'BD3*3 RD*4 BD BD3*3 H'), // model space
  ('r2000+', 'H BS H BD3*6'),
  ('r2000+', 'TV*2'), // DIMPOST DIMAPOST
  ('all', 'BD*9'), // DIMSCALE to DIMTM
  ('r2007+', 'BD*2 BS CMC'), // DIMFXL DIMJOGANG DIMTFILL DIMTFILLCLR
  ('r2000+', 'B*6 BS*3'), // DIMTOL to DIMAZIN
  ('r2007+', 'BS'), // DIMARCSYM
  ('all', 'BD*8'), // DIMTXT to DIMGAP
  ('r2000+', 'BD B BS B*4'), // DIMALTRND to DIMSOXD
  ('all', 'CMC*3'), // DIMCLRD DIMCLRE DIMCLRT
  ('r2000+', 'BS*11 B*2 BS*4 B BS'), // DIMADEC to DIMATFIT
  ('r2007+', 'B'), // DIMFXLON
  ('r2010+', 'B BD TV BD TV'), // DIMTXTDIRECTION to DIMMZS
  ('r2000+', 'H*5'), // DIMTXSTY to DIMBLK2
  ('r2007+', 'H*3'), // DIMLTYPE DIMLTEX1 DIMLTEX2
  ('r2000+', 'BS*2'), // DIMLWD DIMLWE
  ('all', 'H*9'), // control objects
  ('-r2000', 'H'), // viewport entity header control
  ('all', 'H*3'), // dictionaries
  ('r2000+', 'BS*2 TV*2 H*3'), // TSTACKALIGN to PLOTSTYLES
  ('r2004+', 'H*2'), // MATERIALS COLORS
  ('r2007+', 'H'), // VISUALSTYLE
  ('r2013+', 'H'),
  ('r2000+', 'FLAGS INSUNITS CEPSNTYPE TV*2'),
];

/// Header variables for [v]. [sizeWord] is the size in bits that comes
/// first; without a value it is written from R2007.
Uint8List headerVarBytes(
  DwgVersion v, {
  double ltScale = 1,
  int insUnits = 0,
  int flags = 0x2A1D,
  int plotStyleType = 0,
  bool? sizeWord,
}) {
  final d = BitWriter(), h = BitWriter(), s = BitWriter();
  final split = v.isR2007Plus;
  final sized = sizeWord ?? split;
  if (sized) d.rl(0);
  if (v.isR2013Plus) d.bll(0x1234);
  // Every value differs from the last, so a field read out of place
  // doesn't go unnoticed.
  var n = 0;
  void field(String type) {
    n++;
    switch (type) {
      case 'MARKER':
        d.bd(412148564080.0);
      case 'LTSCALE':
        d.bd(ltScale);
      case 'FLAGS':
        d.bl(flags);
      case 'INSUNITS':
        d.bs(insUnits);
      case 'CEPSNTYPE':
        d.bs(plotStyleType);
      case 'SEED':
        d.handle(0, 0x1234);
      case 'B':
        d.bit(n.isEven);
      case 'BS':
        d.bs(n % 5 == 0 ? 0 : n * 7);
      case 'BL':
        d.bl(n * 1000);
      case 'BD':
        d.bd(n % 3 == 0 ? 0 : n * 1.5);
      case 'BD3':
        d.bd3(CadVec3(n + 0.5, 0, 1));
      case 'RD':
        d.rd(n * 2.5);
      case 'TV':
        split ? s.tu('text $n') : d.t('text $n');
      case 'H':
        (split ? h : d).handle(5, n);
      case 'CMC':
        d.bs(v.isR2004Plus ? 0 : n);
        if (v.isR2004Plus) {
          d.bl(0xC2000000 | n);
          d.rc(3);
          split ? s.tu('colour') : d.t('colour');
          split ? s.tu('book') : d.t('book');
        }
      default:
        throw ArgumentError(type);
    }
  }

  bool has(String releases) => switch (releases) {
    'all' => true,
    'r13' => v.isR13R14,
    '-r2000' => !v.isR2004Plus,
    '-r2004' => !v.isR2007Plus,
    'r2000+' => v.isR2000Plus,
    'r2004+' => v.isR2004Plus,
    'r2007+' => v.isR2007Plus,
    'r2010+' => v.isR2010Plus,
    'r2013+' => v.isR2013Plus,
    _ => throw ArgumentError(releases),
  };

  for (final (releases, types) in _fields) {
    if (!has(releases)) continue;
    for (final t in types.split(' ')) {
      final [type, ...count] = t.split('*');
      for (var i = count.isEmpty ? 1 : int.parse(count[0]); i > 0; i--) {
        field(type);
      }
    }
  }
  if (split) {
    d
      ..append(s)
      ..rs(s.length)
      ..bit(true);
    if (sized) d.patchRl(0, d.length);
    d.append(h);
  }
  return d.toBytes();
}
