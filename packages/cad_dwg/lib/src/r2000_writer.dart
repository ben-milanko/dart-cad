import 'dart:typed_data';

import 'bit_reader.dart';
import 'bit_writer.dart';

/// R15 TV strings use the file code page. Escape UTF-16 code units,
/// including a literal backslash that would start an escape on input.
extension R15Bits on BitWriter {
  void tv(String s) {
    final encoded = ansi(s);
    if (encoded.length > 32766 || s.contains('\x00')) {
      throw ArgumentError('DWG string');
    }
    bs(encoded.length + 1);
    bytes(encoded.codeUnits);
    rc(0);
  }

  void pointer(int h) => handle(5, h);
  void soft(int h) => handle(4, h);
  void own(int h) => handle(3, h);
  void entry(int h) => handle(2, h);
}

final _escaped = RegExp(r'[^\x01-\x7f\xa0-\xff]|\\(?=[UuMm]\+)');
String ansi(String s) => s.replaceAllMapped(
  _escaped,
  (m) =>
      r'\U+' +
      m[0]!.codeUnitAt(0).toRadixString(16).padLeft(4, '0').toUpperCase(),
);

/// Object sizes exclude the MS and CRC. The bit count includes the type
/// and itself, but stops immediately before the first handle reference.
class R15Object {
  R15Object(this.id, int type) {
    data.bs(type);
    sizeAt = data.length;
    data
      ..rl(0)
      ..handle(0, id)
      ..bs(0);
  }
  final int id;
  late final int sizeAt;
  final data = BitWriter(), refs = BitWriter();

  void object(int owner, {int dictionary = 0, bool reactor = false}) {
    data.bl(reactor ? 1 : 0);
    refs.soft(owner);
    if (reactor) refs.soft(owner);
    refs.own(dictionary);
  }

  Uint8List finish() {
    data
      ..patchRl(sizeAt, data.length)
      ..append(refs);
    while (data.length % 8 != 0) {
      data.bit(true);
    }
    final w = BitWriter()
      ..ms(data.length ~/ 8)
      ..append(data);
    return _withCrc(w);
  }
}

Uint8List _withCrc(BitWriter w, {bool big = false}) {
  final crc = dwgCrc16(w.toBytes(), 0xc0c1);
  w.rs(big ? (crc >> 8) | (crc << 8) : crc);
  return w.toBytes();
}

const _header = [
  0xcf,
  0x7b,
  0x1f,
  0x23,
  0xfd,
  0xde,
  0x38,
  0xa9,
  0x5f,
  0x7c,
  0x68,
  0xb8,
  0x4e,
  0x6d,
  0x33,
  0x5f,
];
const _classes = [
  0x8d,
  0xa1,
  0xc4,
  0xb8,
  0xc4,
  0xa9,
  0xf8,
  0xc5,
  0xc0,
  0xdc,
  0xf4,
  0x5f,
  0xe7,
  0xcf,
  0xb6,
  0x8a,
];
const _second = [
  0xd4,
  0x7b,
  0x21,
  0xce,
  0x28,
  0x93,
  0x9f,
  0xbf,
  0x53,
  0x24,
  0x40,
  0x09,
  0x12,
  0x3c,
  0xaa,
  0x01,
];
const _preview = [
  0x1f,
  0x25,
  0x6d,
  0x07,
  0xd4,
  0x36,
  0x28,
  0x28,
  0x9d,
  0x57,
  0xca,
  0x3f,
  0x9d,
  0x44,
  0x10,
  0x2b,
];
List<int> _end(List<int> s) => [for (final b in s) b ^ 255];

const r15DefaultDictionary = 500, r15Placeholder = 501, r15Layout = 502;
const _maintenance = 6;

/// ODA ch. 27. A fresh copy has one save and no elapsed or calendar
/// timestamps, matching TDCREATE and TDUPDATE in the main header.
Uint8List _auxiliary(int seed) {
  final w = BitWriter()
    ..bytes([0xff, 0x77, 1])
    ..rs(23)
    ..rs(_maintenance)
    ..rl(1)
    ..rl(-1)
    ..rs(1)
    ..rs(0)
    ..rl(0);
  for (var i = 0; i < 2; i++) {
    w
      ..rs(23)
      ..rs(_maintenance);
  }
  for (final n in [5, 0x893, 5, 0x893, 0, 1]) {
    w.rs(n);
  }
  w
    ..bytes(Uint8List(5 * 4 + 2 * 8))
    ..rl(seed < 0x7fffffff ? seed : -1)
    ..rl(0)
    ..rs(0)
    ..rs(1)
    ..bytes(Uint8List(3 * 4))
    ..rl(1)
    ..bytes(Uint8List(4 * 4));
  return w.toBytes();
}

/// ODA chapters 3, 9–11 and 22–26. Write in handle order so even a
/// sequential reader encounters vertices and attributes in their chains.
Uint8List r15File(
  BitWriter variables,
  Map<int, Uint8List> objects,
  List<int> handles,
  bool metric,
) {
  const start = 25 + 6 * 9 + 2 + 16;
  final body = BytesBuilder(copy: false);
  int here() => start + body.length;
  final sections = <(int, int)>[];
  void section(List<int> sentinel, BitWriter payload) {
    final bytes = payload.toBytes();
    sections.add((here(), bytes.length + 38));
    body
      ..add(sentinel)
      ..add(
        _withCrc(
          BitWriter()
            ..rl(bytes.length)
            ..bytes(bytes),
        ),
      )
      ..add(_end(sentinel));
  }

  // In R2000 the sixth locator points just past the file header.
  final aux = _auxiliary(handles.first);
  body.add(aux);
  final preview = here();
  body
    ..add(_preview)
    ..add([5, 0, 0, 0, 0])
    ..add(_end(_preview));
  section(_header, variables);
  final classes = BitWriter();
  for (final (number, cpp, dxf) in const [
    (r15DefaultDictionary, 'AcDbDictionaryWithDefault', 'ACDBDICTIONARYWDFLT'),
    (r15Placeholder, 'AcDbPlaceHolder', 'ACDBPLACEHOLDER'),
    (r15Layout, 'AcDbLayout', 'LAYOUT'),
  ]) {
    classes
      ..bs(number)
      ..bs(0)
      ..tv('AutoCAD 2000')
      ..tv(cpp)
      ..tv(dxf)
      ..bit(false)
      ..bs(0x1f3);
  }
  section(_classes, classes);
  body.add(Uint8List(0x200));
  final first = here();
  final map = BytesBuilder(copy: false);
  var page = BitWriter();
  var lastId = 0, lastPos = 0;
  void flush() {
    final size = page.length ~/ 8 + 2;
    map.add(
      _withCrc(
        BitWriter()
          ..rc(size >> 8)
          ..rc(size)
          ..append(page),
        big: true,
      ),
    );
    page = BitWriter();
    lastId = lastPos = 0;
  }

  for (final id in objects.keys.toList()..sort()) {
    if (page.length ~/ 8 > 2020) flush();
    page
      ..umc(id - lastId)
      ..mc(here() - lastPos);
    lastId = id;
    lastPos = here();
    body.add(objects[id]!);
  }
  flush();
  flush(); // Empty terminator has its own big-endian CRC.
  sections.add((here(), map.length));
  body.add(map.takeBytes());

  sections.add((here(), 53));
  body.add(
    (BitWriter()
          ..rl(0)
          ..rl(objects.length + 3)
          ..bytes([0xa7, 0x62, 0x25, 0, 0xf6, 0xaf, 0x25, 2])
          ..rl(first)
          ..bytes([
            4,
            0x32,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0x64,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            2,
            0,
            0,
            0,
            0,
            0,
            0,
            255,
            255,
            255,
            255,
            0,
            0,
            0,
            0,
          ]))
        .toBytes(),
  );
  // The template follows the second header. As in R2000 files, only
  // the primary locator has its final address.
  sections
    ..add((0, 0))
    ..add((start, aux.length));

  final version = [...'AC1015'.codeUnits, 0, 0, 0, 0, 0, _maintenance, 1];
  // R15 files repeat the version bytes and store a locator count. The
  // example in chapter 26 stops at R14 with four fixed locators.
  final second = BitWriter()
    ..rl(0)
    ..bl(here())
    ..bytes(version)
    ..bs(23 | (_maintenance << 8))
    ..rs(30)
    ..bs(sections.length);
  for (final (i, (pos, len)) in sections.indexed) {
    second
      ..rc(i)
      ..bl(pos)
      ..bl(len);
  }
  second.bs(handles.length);
  for (final (i, id) in handles.indexed) {
    final h = BitWriter()..handle(0, id);
    final bytes = h.toBytes();
    second
      ..rc(bytes.first)
      ..rc(i)
      ..bytes(bytes.sublist(1));
  }
  while (second.length % 8 != 0) {
    second.bit(false);
  }
  second.patchRl(0, second.length ~/ 8 + 2 + 8);
  body
    ..add(_second)
    ..add(_withCrc(second))
    ..add(Uint8List(8))
    ..add(_end(_second));
  sections[4] = (here(), 4);
  body.add([0, 0, metric ? 1 : 0, 0]);
  final head = BitWriter()
    ..bytes(version)
    ..rl(preview)
    ..rc(23)
    ..rc(_maintenance)
    ..rs(30)
    ..rl(sections.length);
  for (final (i, (pos, len)) in sections.indexed) {
    head
      ..rc(i)
      ..rl(pos)
      ..rl(len);
  }
  head
    ..rs(dwgCrc16(head.toBytes(), 0) ^ 0x8461)
    ..bytes([
      0x95,
      0xa0,
      0x4e,
      0x28,
      0x99,
      0x82,
      0x1a,
      0xe5,
      0x5e,
      0x41,
      0xe0,
      0x5f,
      0x9d,
      0x3a,
      0x4d,
      0,
    ]);
  return (BytesBuilder(copy: false)
        ..add(head.toBytes())
        ..add(body.takeBytes()))
      .takeBytes();
}
