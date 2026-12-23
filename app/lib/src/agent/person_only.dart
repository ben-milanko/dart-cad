/// Questions that only the person may answer. While there is one, agents
/// can't press, type or run anything.
abstract final class PersonOnly {
  static final _asked = <String>[];

  /// What the person is being asked.
  static String? get question => _asked.lastOrNull;

  /// Runs [ask], which shows [question] and waits for the answer.
  static Future<T> ask<T>(String question, Future<T> Function() ask) async {
    _asked.add(question);
    try {
      return await ask();
    } finally {
      _asked.remove(question);
    }
  }
}
