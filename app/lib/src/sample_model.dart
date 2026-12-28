import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'document_tab.dart';

/// Whether the sample model was opened by itself once, a bool.
const sampleShownKey = 'sampleShown';

/// A tab with the model that comes with the app: DART CAD, each letter made
/// in another way, on a sheet metal stand. `tool/sample_model.dart` makes it.
DocumentTab sampleTab() => DocumentTab.file(
  'DartCAD',
  read: () async {
    final data = await rootBundle.load('assets/sample.dxf.gz');
    return compute(_unpack, Uint8List.sublistView(data));
  },
);

Uint8List _unpack(Uint8List bytes) => GZipDecoder().decodeBytes(bytes);
