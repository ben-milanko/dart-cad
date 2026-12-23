import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

Matcher failsWith(String text) => throwsA(
  isA<FormulaException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  test('formulas come to what they say', () {
    double of(String s) =>
        Formula(s)
            .value((n) => const {'a': 6.0, 'Breite_2': 4.0, 'é': 1.0}[n]!);
    for (final (s, v) in [
      ('12', 12.0),
      ('.5', 0.5),
      ('5.', 5),
      ('1e3', 1000),
      ('2*15', 30),
      ('1 + 2 * 3', 7),
      ('(1 + 2) * 3', 9),
      ('10 - 4 - 3', 3),
      ('10 − 4', 6),
      ('24 / 4 / 2', 3),
      ('3 × 4 ÷ 2 · 5', 30),
      ('-a', -6),
      ('--a', 6),
      ('+a - -1', 7),
      ('-2^2', -4),
      ('2^3^2', 512),
      ('2^-1', 0.5),
      ('a / 2 - 1.5', 1.5),
      ('Breite_2*é', 4),
      ('sin(30) + cos( 60 )', 1),
      ('cos(90)', 0),
      ('tan(45)', 1),
      ('asin(1) + acos(1) + atan(1)', 135),
      ('sqrt(16) + abs(-2)', 6),
      ('round(2.6) + floor(2.6) + ceil(2.2)', 8),
      ('min(3, a; 2)', 2),
      ('max(3, a)', 6),
      ('2 * pi', 2 * math.pi),
    ]) {
      expect(of(s), closeTo(v, 1e-12), reason: s);
    }
    expect(Formula('a + sin(b) + a').names, {'a', 'b'});
  });

  test('says what is wrong with one', () {
    for (final s in [
      '',
      '1 +',
      '(1',
      '1)',
      '1 2',
      'a b',
      '*2',
      '#',
      'sin(1, 2)',
      'sin(1',
      '1..2',
      '${'(' * 300}1${')' * 300}',
      '${'2^' * 300}1',
    ]) {
      expect(() => Formula(s), failsWith('is not a formula'), reason: s);
    }
    expect(() => Formula('foo(1)'), failsWith('no function foo'));
    expect(() => Formula('1/0').value((_) => 0), failsWith('not a number'));
    expect(
      () => Formula('sqrt(0-1)').value((_) => 0),
      failsWith('not a number'),
    );
    expect(const FormulaException('x').toString(), 'FormulaException: x');
  });

  test('a name is changed only where it stands', () {
    expect(
      Formula('w + ww - sin(w)*w2 / w').renamed('w', 'width'),
      'width + ww - sin(width)*w2 / width',
    );
    expect(Formula('2 + 1').renamed('w', 'width'), '2 + 1');
    expect(Formula.rename('w +', 'w', 'width'), 'w +');
  });

  group('named sizes', () {
    final p = Parameters.none
        .set('flange', '10')
        .set('width', '120')
        .set('flange', ' width / 2 - 1.5 ');

    test('follow each other, whatever their order', () {
      expect(p.names, ['flange', 'width']);
      expect(p.formulaOf('flange'), 'width / 2 - 1.5');
      expect(p.valueOf('flange'), 58.5);
      expect(p.set('width', '100').valueOf('flange'), 48.5);
      expect(p.evaluate('flange * 2'), 117);
      expect(p.valueOf('x'), isNull);
      expect(p.isEmpty, isFalse);
    });

    test('refuse what leaves one without a value', () {
      expect(() => p.set('width', 'flange'), failsWith('depends on itself'));
      expect(() => p.set('a', 'a + 1'), failsWith('a depends on itself'));
      expect(() => p.set('a', 'b'), failsWith('no size called b'));
      expect(() => p.set('2a', '1'), failsWith('made of letters'));
      expect(() => p.set('', '1'), failsWith('made of letters'));
      expect(() => p.set('sin', '1'), failsWith('already has a meaning'));
      expect(() => p.set('pi', '1'), failsWith('already has a meaning'));
      expect(() => p.remove('width'), failsWith('no size called width'));
      expect(p.remove('flange').names, ['width']);
      expect(() => p.evaluate('depth'), failsWith('no size called depth'));
    });

    test('are renamed everywhere', () {
      final q = p.rename('width', 'w');
      expect(q.names, ['flange', 'w']);
      expect(q.formulaOf('flange'), 'w / 2 - 1.5');
      expect(p.rename('width', 'width'), same(p));
      expect(() => p.rename('width', 'flange'), failsWith('already is'));
      expect(() => p.rename('width', 'a b'), failsWith('made of letters'));
    });

    test('are read back, without those that are broken', () {
      final back = Parameters.fromJson(jsonDecode(jsonEncode(p.toJson())));
      expect(back.names, p.names);
      expect(back.valueOf('flange'), 58.5);
      expect(Parameters.fromJson(null).isEmpty, isTrue);
      final some = Parameters.fromJson([
        {'name': 'c', 'formula': 'b * 2'},
        {'name': 'a', 'formula': '1 +'},
        {'name': 'b', 'formula': '3'},
        {'name': 'd', 'formula': 'a'},
        5,
      ]);
      expect(some.names, ['b', 'c']);
      expect(some.valueOf('c'), 6);
    });
  });
}
