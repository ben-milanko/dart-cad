import 'entities.dart';

/// Sorts [entities] by [rank], keeping the order of equals. One without a
/// rank stays behind the entity it followed.
void sortByDrawOrder(List<CadEntity> entities, int? Function(CadEntity) rank) {
  var last = -1;
  final keyed =
      [
        for (var i = 0; i < entities.length; i++)
          (last = rank(entities[i]) ?? last, i, entities[i]),
      ]..sort((a, b) {
        final c = a.$1.compareTo(b.$1);
        return c != 0 ? c : a.$2.compareTo(b.$2);
      });
  for (var i = 0; i < keyed.length; i++) {
    entities[i] = keyed[i].$3;
  }
}
