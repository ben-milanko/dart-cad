import 'dart:math' as math;
import 'dart:typed_data';

/// The most bytes any one section or page of [file] may unpack to.
///
/// Sizes in a damaged header can be anything up to 2^64. Real sections
/// unpack to a few times the size of the file, so this only stops sizes
/// that can't be right.
int maxUnpackedSize(Uint8List file) => (64 << 20) + file.length * 32;

/// Collects the damaged pages of one section into a single warning.
class PageDamage {
  PageDamage(this.section, this.pages);

  final String section;

  /// Pages the section lists.
  final int pages;

  var _damaged = 0;
  String? _first;

  void add(String reason) {
    _damaged++;
    _first ??= reason;
  }

  void report(List<String>? warnings) {
    if (_damaged == 0) return;
    warnings?.add(
      'section $section: ${math.min(_damaged, pages)} of $pages pages '
      'damaged ($_first)',
    );
  }
}
