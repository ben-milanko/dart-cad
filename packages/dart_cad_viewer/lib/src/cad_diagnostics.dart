/// How long a kind of work took.
class CadTiming {
  int count = 0;
  Duration last = Duration.zero, worst = Duration.zero, total = Duration.zero;

  Duration get average => count == 0 ? Duration.zero : total ~/ count;

  void add(Duration took) {
    count++;
    last = took;
    total += took;
    if (took > worst) worst = took;
  }
}

/// What the viewer tells of its own work, for finding faults and what is slow.
///
/// Costs next to nothing, so it always counts. Nothing is kept of the lines
/// unless a host sets [log].
abstract final class CadDiagnostics {
  /// Gets a line for each command and note, and for work that took so long
  /// that it was felt. They can hold what is in the drawing.
  static void Function(String line)? log;

  /// Work that takes longer than this goes to the [log].
  static const slow = Duration(milliseconds: 100);

  /// By the name of the work, in English.
  static final timings = <String, CadTiming>{};

  /// Runs [work] and counts how long it takes.
  static T time<T>(String name, T Function() work) {
    final clock = Stopwatch()..start();
    try {
      return work();
    } finally {
      final took = clock.elapsed;
      (timings[name] ??= CadTiming()).add(took);
      if (took > slow) log?.call('$name took ${took.inMilliseconds} ms');
    }
  }

  /// Whether the last picture of the 3D view came from the graphics card;
  /// null before the first.
  static bool? sceneOnGpu;

  /// Why the graphics card can't be used for the 3D view, once that is known.
  static String? noGpu;
}
