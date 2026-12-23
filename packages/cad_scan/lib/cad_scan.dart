/// Reads the files of 3D scanners and phone apps, and finds what is flat in
/// them and what a plane cuts them in.
library;

export 'src/reader.dart'
    show CadScanFormat, ScanException, ScanProblem, readScan, scanFormatOf;
export 'src/slice.dart' show ScanSlice, sliceScan;
export 'src/surface.dart' show ScanLie, ScanSurface, flatSurfaceAt, lieOf;
