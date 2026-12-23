/// Fits editable sheet metal parts to 3D scans, and measures how far a scan
/// is from a part.
library;

export 'src/deviation.dart' show ScanDeviation, TriangleGrid, deviationOf;
export 'src/sheet_fit.dart'
    show
        FittedBend,
        SheetFit,
        SheetFitException,
        SheetFitOptions,
        SheetFitProblem,
        fitSheetMetal;
