import 'assembly.dart';

/// What a parts list says about a part, as far as it is known.
class PartDetails {
  const PartDetails({
    this.name = '',
    this.material = '',
    this.thickness,
    this.flatSize,
    this.mass,
    this.assembly,
  });

  final String name, material;

  /// Of the sheet.
  final double? thickness;

  /// Length and width of the flat pattern.
  final (double, double)? flatSize;

  /// Of one.
  final double? mass;

  /// The parts it is made of, when it is an assembly itself.
  final Assembly? assembly;
}

class PartsListRow {
  const PartsListRow(this.number, this.design, this.details, this.quantity);

  /// From 1, in the order parts were added.
  final int number;

  /// See [AssemblyPart.design].
  final String design;
  final PartDetails details;
  final int quantity;

  double? get totalMass => switch (details.mass) {
    null => null,
    final m => m * quantity,
  };
}

/// Counts the parts of [assembly], copies included. [details] looks up what
/// is known about a design, and names those that have no name of their own.
///
/// With [deep], assemblies within it are counted as the parts they are made
/// of instead of as one.
List<PartsListRow> partsList(
  Assembly assembly,
  PartDetails? Function(AssemblyPart part) details, {
  bool deep = false,
}) {
  final counts = <String, int>{};
  final known = <String, PartDetails>{};
  void count(Assembly a, int times, Set<String> within) {
    final here = <String, (AssemblyPart, int)>{};
    for (final p in a.placed) {
      final n = here[p.part.design]?.$2 ?? 0;
      here[p.part.design] = (here[p.part.design]?.$1 ?? p.part, n + 1);
    }
    for (final MapEntry(key: design, value: (part, n)) in here.entries) {
      final about = known[design] ??= () {
        final d = details(part) ?? const PartDetails();
        if (d.name.isNotEmpty) return d;
        return PartDetails(
          name: part.name.isNotEmpty ? part.name : part.block ?? '',
          material: d.material,
          thickness: d.thickness,
          flatSize: d.flatSize,
          mass: d.mass,
          assembly: d.assembly,
        );
      }();
      final inner = about.assembly;
      // One that holds itself would never end.
      if (deep && inner != null && !within.contains(design)) {
        count(inner, times * n, {...within, design});
      } else {
        counts[design] = (counts[design] ?? 0) + times * n;
      }
    }
  }

  count(assembly, 1, const {});
  return [
    for (final (i, MapEntry(key: design, value: n)) in counts.entries.indexed)
      PartsListRow(i + 1, design, known[design]!, n),
  ];
}
