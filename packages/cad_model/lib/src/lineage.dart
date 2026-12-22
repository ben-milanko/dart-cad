import 'entities.dart';

final _origins = Expando<CadEntity>('replaced entity');

/// Notes that [now] is a changed version of [before], which it replaces or
/// is a copy of. Entities are immutable, so an edit swaps them; a writer that
/// changes a file in place uses this to find the object in the file that an
/// entity came from.
void recordReplacement(CadEntity before, CadEntity now) {
  if (!identical(before, now)) _origins[now] = originalEntity(before);
}

/// The entity that [e] descends from through any number of edits:
/// the one that was read from the file, unless [e] is new.
CadEntity originalEntity(CadEntity e) => _origins[e] ?? e;
