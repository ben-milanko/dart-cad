import 'dart:typed_data';

import 'cfb.dart';

const _free = 0xFFFFFFFF;
const _end = 0xFFFFFFFE;
const _fatSector = 0xFFFFFFFD;
const _difatSector = 0xFFFFFFFC;
const _miniCutoff = 4096;

/// [file] with some streams' contents [replaced], by path.
///
/// Every other stream, and the directory with its names, order, class ids
/// and times, stays as it is; only where things are in the file changes,
/// as it is laid out again without gaps.
///
/// A path in [replaced] that isn't in the file becomes a new stream, which
/// is only possible in a storage with nothing in it: the entries of a
/// storage are a balanced tree, and one entry is always balanced.
Uint8List rewriteCfb(CfbFile file, Map<String, Uint8List> replaced) {
  final size = file.sectorSize;
  final perSector = size ~/ 4;
  final contents = <int, Uint8List>{};
  for (final (i, e) in file.entries.indexed) {
    if (e.isStream) contents[i] = replaced[e.path] ?? file.read(e);
  }

  // Directory entries fill whole sectors; the spare ones are unused.
  var directory = BytesBuilder()
    ..add(Uint8List.sublistView(file.directory, 0, file.entries.length * 128));
  final paths = {for (final e in file.entries) e.path};
  for (final MapEntry(:key, :value) in replaced.entries) {
    if (paths.contains(key)) continue;
    final slash = key.lastIndexOf('/');
    final parent = file.entries.indexWhere(
      (e) => e.type == 1 && e.path == key.substring(0, slash),
    );
    if (parent < 0 || file.entries[parent].child < file.entries.length) {
      throw CfbFormatException('no place for a stream: $key');
    }
    final index = directory.length ~/ 128;
    directory.add(_newStream(key.substring(slash + 1)));
    final bytes = directory.takeBytes();
    ByteData.sublistView(bytes)
        .setUint32(parent * 128 + 0x4C, index, Endian.little);
    directory = BytesBuilder()..add(bytes);
    contents[index] = value;
  }
  while (directory.length % size != 0) {
    directory.add(_unusedEntry());
  }
  final dirBytes = directory.takeBytes();
  final dir = ByteData.sublistView(dirBytes);

  // Small streams share the mini stream, in sectors of 64 bytes.
  final mini = BytesBuilder();
  final miniFat = <int>[];
  final fat = <int>[];
  final data = BytesBuilder();
  int store(Uint8List bytes) {
    if (bytes.isEmpty) return _end;
    final start = fat.length;
    final n = (bytes.length + size - 1) ~/ size;
    for (var i = 1; i <= n; i++) {
      fat.add(i == n ? _end : start + i);
    }
    data
      ..add(bytes)
      ..add(Uint8List(n * size - bytes.length));
    return start;
  }

  void place(int index, int start, int length) => dir
    ..setUint32(index * 128 + 0x74, start, Endian.little)
    ..setUint32(index * 128 + 0x78, length, Endian.little)
    ..setUint32(index * 128 + 0x7C, 0, Endian.little);

  for (final MapEntry(key: index, value: bytes) in contents.entries) {
    if (bytes.length >= _miniCutoff || bytes.isEmpty) {
      place(index, store(bytes), bytes.length);
      continue;
    }
    final start = miniFat.length;
    final n = (bytes.length + 63) ~/ 64;
    for (var i = 1; i <= n; i++) {
      miniFat.add(i == n ? _end : start + i);
    }
    mini
      ..add(bytes)
      ..add(Uint8List(n * 64 - bytes.length));
    place(index, start, bytes.length);
  }
  final miniBytes = mini.takeBytes();
  place(0, store(miniBytes), miniBytes.length);
  while (miniFat.length % perSector != 0) {
    miniFat.add(_free);
  }
  final miniFatStart = store(_words(miniFat));
  final dirStart = store(dirBytes);

  // The FAT covers itself and the sectors that list it past the 109 the
  // header has room for.
  final used = fat.length;
  var fatSectors = 0, difatSectors = 0;
  while (true) {
    final f = (used + fatSectors + difatSectors + perSector - 1) ~/ perSector;
    final d = f <= 109 ? 0 : (f - 109 + perSector - 2) ~/ (perSector - 1);
    if (f == fatSectors && d == difatSectors) break;
    fatSectors = f;
    difatSectors = d;
  }
  fat
    ..addAll(List.filled(fatSectors, _fatSector))
    ..addAll(List.filled(difatSectors, _difatSector));
  while (fat.length % perSector != 0) {
    fat.add(_free);
  }
  final difatStart = used + fatSectors;
  final difat = <int>[];
  for (var i = 109, s = 1; i < fatSectors; s++) {
    for (var k = 0; k < perSector - 1; k++, i++) {
      difat.add(i < fatSectors ? used + i : _free);
    }
    difat.add(s < difatSectors ? difatStart + s : _end);
  }

  final header = Uint8List(size)
    ..setRange(0, 512, Uint8List.sublistView(file.bytes, 0, 512));
  final h = ByteData.sublistView(header);
  void set(int at, int v) => h.setUint32(at, v, Endian.little);
  h.setUint16(0x1A, size == 4096 ? 4 : 3, Endian.little);
  h.setUint16(0x1E, size == 4096 ? 12 : 9, Endian.little);
  h.setUint16(0x20, 6, Endian.little);
  // Only version 4 counts the directory's sectors.
  set(0x28, size == 4096 ? dirBytes.length ~/ size : 0);
  set(0x2C, fatSectors);
  set(0x30, dirStart);
  set(0x38, _miniCutoff);
  set(0x3C, miniFatStart);
  set(0x40, miniFat.length ~/ perSector);
  set(0x44, difatSectors == 0 ? _end : difatStart);
  set(0x48, difatSectors);
  for (var i = 0; i < 109; i++) {
    set(0x4C + i * 4, i < fatSectors ? used + i : _free);
  }
  return (BytesBuilder(copy: false)
        ..add(header)
        ..add(data.takeBytes())
        ..add(_words(fat))
        ..add(_words(difat)))
      .takeBytes();
}

Uint8List _words(List<int> values) {
  final d = ByteData(values.length * 4);
  for (final (i, v) in values.indexed) {
    d.setUint32(i * 4, v, Endian.little);
  }
  return d.buffer.asUint8List();
}

Uint8List _unusedEntry() {
  final d = ByteData(128);
  for (final at in const [0x44, 0x48, 0x4C]) {
    d.setUint32(at, _free, Endian.little);
  }
  return d.buffer.asUint8List();
}

Uint8List _newStream(String name) {
  final bytes = _unusedEntry();
  final d = ByteData.sublistView(bytes);
  for (final (i, u) in name.codeUnits.indexed) {
    d.setUint16(i * 2, u, Endian.little);
  }
  d.setUint16(0x40, (name.length + 1) * 2, Endian.little);
  d.setUint8(0x42, 2);
  d.setUint8(0x43, 1); // black: it is the root of its storage's tree
  return bytes;
}
