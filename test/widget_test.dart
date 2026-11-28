import 'package:flutter_test/flutter_test.dart';
import 'package:rehala_exchange/calculator.dart';

void main() {
  test('Arabic and Persian decimals match original parser', () {
    expect(parseNumber(' ٢٠٫٥ '), 20.5);
    expect(parseNumber('۰٫۲۹۵'), .295);
    expect(parseNumber('0,295'), .295);
    for (final value in ['', '-1', '1e3', '1.2.3', 'NaN', 'Infinity']) {
      expect(parseNumber(value), isNull);
    }
  });
  test('both formula directions match source', () {
    expect(sale('76', '20', true), closeTo(77.551020408, 1e-8));
    expect(sale('0.295', '20', false), closeTo(.2891, 1e-10));
    expect(formatNumber(sale('76', '20', true)), '77.55102041');
    expect(sale('2', '0', true), 2);
    expect(sale('2', '1000', true), isNull);
    expect(sale('0', '20', true), isNull);
    expect(validProfit('999.9'), isTrue);
    expect(validProfit('-1'), isFalse);
  });
  test('reference order and reset values are unchanged', () {
    expect(currencies.length, 9);
    expect(CalculatorState.fresh().rates, [
      '76',
      '0.295',
      '1.196',
      '81',
      '0.98',
      '2.475',
      '170',
      '1.15',
      '170',
    ]);
    expect(CalculatorState.fresh().profit, '20');
    expect(currencies.map((c) => c.inverse), [
      true,
      false,
      true,
      true,
      true,
      false,
      true,
      false,
      true,
    ]);
  });
  test('format preserves integers and tiny nonzero numbers', () {
    expect(formatNumber(100), '100');
    expect(formatNumber(0), '0');
    expect(formatNumber(.0000000001), isNot('0'));
    expect(formatNumber(null), '—');
  });
  test('storage rejects invalid or incomplete state', () {
    expect(CalculatorState.decode('{broken'), isNull);
    expect(CalculatorState.decode('{"profit":"20","rates":[]}'), isNull);
    final original = CalculatorState.fresh();
    expect(CalculatorState.decode(original.encode())!.rates, original.rates);
    expect(original.copyText(), contains('نيجيريا | 76 | 77.55102041'));
  });
}
