/// Assigns table names that AutoCAD accepts: invalid characters become
/// `_` and names that collide case-insensitively get a numeric suffix.
class CadTableNames {
  CadTableNames({this.allowStar = false, this.isXrefName});

  final bool allowStar;

  /// Whether a name containing `|` belongs to an xref (`SITE|WALLS`), the
  /// one place AutoCAD allows that character.
  final bool Function(String)? isXrefName;
  final _map = <String, String>{};
  final _used = <String>{};
  final order = <String>[];

  static final invalid = RegExp(r'[<>/\\":;?*|=`,\x00-\x1F]');

  bool uses(String name) => _used.contains(name.toUpperCase());

  bool has(String original) => _map.containsKey(original);

  /// Registers [original] (once) and returns its output name.
  String add(String original, {String? fixed}) {
    final known = _map[original];
    if (known != null) return known;
    var name = fixed ?? original;
    if (fixed == null) {
      final star = allowStar && name.startsWith('*');
      final bar = isXrefName?.call(name) ?? false ? name.indexOf('|') : -1;
      name =
          (star ? '*' : '') +
          name.substring(star ? 1 : 0).replaceAll(invalid, '_');
      if (bar > 0) name = name.replaceRange(bar, bar + 1, '|');
      name = name.trim();
      if (name.isEmpty || name == '*') name = '${name}UNNAMED';
    }
    var unique = name;
    for (var n = 2; _used.contains(unique.toUpperCase()); n++) {
      unique = '${name}_$n';
    }
    _used.add(unique.toUpperCase());
    _map[original] = unique;
    order.add(original);
    return unique;
  }

  /// Makes [original] write as the already registered [target] name.
  void alias(String original, String target) =>
      _map.putIfAbsent(original, () => target);

  String operator [](String original) => _map[original] ?? add(original);
}
