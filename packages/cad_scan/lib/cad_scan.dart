/// Reads the files of 3D scanners and phone apps, and finds what is flat in
/// them.
library;

export 'src/reader.dart'
    show CadScanFormat, ScanException, ScanProblem, readScan, scanFormatOf;
export 'src/surface.dart' show ScanLie, ScanSurface, flatSurfaceAt, lieOf;
