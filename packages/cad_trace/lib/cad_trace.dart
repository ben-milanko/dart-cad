/// Outlines of flat parts from photos, at true size.
library;

export 'src/camera.dart' show SheetCamera;
export 'src/marker_finder.dart' show FoundMarker, findMarkers;
export 'src/marker_sheet.dart' show MarkerSheet, SheetMarker;
export 'src/paper.dart' show findPaper, snapToPaper, straighten;
export 'src/photo.dart' show Photo, focalLength35;
export 'src/outline_fit.dart'
    show FittedOutline, FittedPart, OutlineFitOptions, fitCircle, fitOutlines;
export 'src/run_fit.dart' show FittedRun, RunFitOptions, fitRuns;
export 'src/solve.dart' show Pt;
export 'src/stroke_trace.dart'
    show Stroke, StrokeOptions, StrokeTrace, traceStrokes;
export 'src/trace.dart'
    show
        FlatPhoto,
        PhotoTrace,
        TraceException,
        TraceOptions,
        TraceProblem,
        TracedPart,
        flattenPhoto,
        traceParts;
