import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const degree = math.pi / 180;

BendTableRow row(
  BendValue by,
  double value, {
  double t = 2,
  double r = 3,
  double angle = 90,
}) =>
    BendTableRow.of(by, value, thickness: t, radius: r, angle: angle * degree);

void main() {
  double flat(BendRule rule, {double angle = 90, double r = 3, double t = 2}) =>
      rule.allowance(angle: angle * degree, radius: r, thickness: t);
  double k(double k, {double angle = 90, double r = 3}) =>
      flat(KFactorRule(k), angle: angle, r: r);

  test('says the same by K-factor, allowance or deduction', () {
    final given = row(BendValue.deduction, 4);
    expect(given.as(BendValue.allowance)!.value, closeTo(6, 1e-9));
    for (final by in BendValue.values) {
      final same = given.as(by)!;
      expect(same.by, by);
      expect(same.as(BendValue.deduction)!.value, closeTo(4, 1e-9));
      expect(flat(BendTableRule([same])), closeTo(6, 1e-9));
    }
    final hem = row(BendValue.kFactor, 0.4, angle: 180);
    expect(hem.as(BendValue.deduction), isNull);
    expect(
      hem.as(BendValue.allowance)!.value,
      closeTo(k(0.4, angle: 180), 1e-9),
    );
    expect(
      row(BendValue.deduction, 1, angle: 180).as(BendValue.kFactor),
      isNull,
    );
  });

  test('goes in a straight line between two radii', () {
    for (final by in [BendValue.allowance, BendValue.deduction]) {
      final table = BendTableRule([
        row(by, 5, r: 2),
        row(by, 7, r: 4),
        row(by, 99, r: 8),
      ]);
      final v = row(BendValue.allowance, flat(table)).as(by)!.value;
      expect(v, closeTo(6, 1e-9), reason: '$by');
      expect(flat(table, r: 1), k(0.44, r: 1));
      expect(flat(table, r: 9), k(0.44, r: 9));
    }
  });

  test('a K-factor also holds for other angles', () {
    final table = BendTableRule([
      row(BendValue.kFactor, 0.3, angle: 60),
      row(BendValue.kFactor, 0.4),
    ], otherwise: const KFactorRule(0.5));
    expect(flat(table, angle: 20), closeTo(k(0.3, angle: 20), 1e-9));
    expect(flat(table, angle: 75), closeTo(k(0.35, angle: 75), 1e-9));
    expect(flat(table, angle: 180), closeTo(k(0.4, angle: 180), 1e-9));
    expect(
      flat(table, t: 3),
      flat(const KFactorRule(0.5), t: 3),
      reason: 'another thickness',
    );
  });

  test('takes rows of different kinds together', () {
    final table = BendTableRule([
      row(BendValue.kFactor, 0.3, angle: 60),
      row(BendValue.allowance, k(0.4)),
      row(BendValue.deduction, 1, angle: 180), // says nothing
      row(BendValue.kFactor, 1, angle: 0),
    ]);
    expect(flat(table, angle: 75), closeTo(k(0.35, angle: 75), 1e-9));
    bool covers(double angle) =>
        table.covers(angle: angle * degree, radius: 3, thickness: 2);
    expect(
      [
        for (final a in [0.0, 30.0, 90.0, 100.0]) covers(a),
      ],
      [false, true, true, false],
    );
  });

  test('is saved, also as it was before', () {
    final table = BendTableRule([
      for (final by in BendValue.values) row(by, 1.5),
    ], otherwise: const Din6935Rule());
    final json = jsonEncode(table.toJson());
    final back = BendRule.fromJson(jsonDecode(json)) as BendTableRule;
    expect(
      [for (final r in back.rows) (r.by, r.value)],
      [for (final by in BendValue.values) (by, 1.5)],
    );
    expect(back.otherwise, isA<Din6935Rule>());
    expect(jsonEncode(back.toJson()), json);
    final old = BendRule.fromJson(
      jsonDecode(
        '{"type":"table","rows":[[2,3,1.5,4]],"otherwise":{"type":"k","k":0.4}}',
      ),
    );
    expect((old as BendTableRule).rows.single.by, BendValue.deduction);
    expect(old.copyWith(rows: const []).otherwise, isA<KFactorRule>());
    expect(old.copyWith(otherwise: const Din6935Rule()).rows, hasLength(1));
  });

  group('CSV', () {
    test('is written and read back', () {
      final rows = [
        row(BendValue.kFactor, 0.41, t: 1.2),
        row(BendValue.allowance, 6.125, angle: 45),
        row(BendValue.deduction, 3, r: 10),
      ];
      final csv = BendTableRule(rows).toCsv();
      expect(csv.split('\r\n'), [
        'Thickness,Radius,Angle,K-factor,Allowance,Deduction',
        '1.2,3,90,0.41,,',
        '2,3,45,,6.125,',
        '2,10,90,,,3',
        '',
      ]);
      final back = BendTableRule.rowsFromCsv(csv);
      expect(BendTableRule(back).toCsv(), csv);
    });

    test('comes in other shapes', () {
      for (final text in [
        '\ufeff"Bend angle (deg)";"Note";"Gauge [mm]";"BD (mm)";"Inside radius"\n'
            '90;"mild";1,5;2,75;3\n\n;;;;\n',
        '\r\nA\tx\tT\tBD\tR\r90\t\t1.5\t2.75\t3',
      ]) {
        final r = BendTableRule.rowsFromCsv(text).single;
        expect((r.by, r.value), (BendValue.deduction, 2.75));
        expect((r.thickness, r.radius), (1.5, 3));
        expect(r.angle, closeTo(math.pi / 2, 1e-12));
      }
    });

    test('says which line is wrong', () {
      void bad(String text, int? line, String words) => expect(
        () => BendTableRule.rowsFromCsv(text),
        throwsA(
          isA<BendTableException>()
              .having((e) => e.line, 'line', line)
              .having((e) => '$e', 'message', contains(words)),
        ),
      );
      const head = 'T,R,A,BD\n';
      bad('', null, 'name the columns');
      bad('hello', null, 'name the columns');
      bad('T,R,A\n1,2,3', null, 'Deduction');
      bad('${head}2,3,90,4\n2,3,ninety,4', 3, 'Line 3');
      bad('${head}2,3,90', 2, 'Line 2');
      bad('${head}2,3,180,4', 2, 'Line 2');
      bad('${head}0,3,90,4', 2, 'Line 2');
    });
  });
}
