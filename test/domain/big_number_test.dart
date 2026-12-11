import 'package:fibra_tycoon/domain/big_number.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('operações básicas', () {
      const a = Money(10);
      const b = Money(4);
      expect((a + b).value, 14);
      expect((a - b).value, 6);
      expect((a * 3).value, 30);
      expect((a / 4).value, 2.5);
      expect(a > b, isTrue);
      expect(Money.min(a, b), b);
      expect(Money.max(a, b), a);
    });
  });

  group('MoneyFormatter.number', () {
    final cases = <double, String>{
      0: '0',
      0.1: '0,1',
      12: '12',
      12.5: '12,5',
      150: '150',
      999: '999',
      999.6: '1,00 K', // arredondaria para "1000" sem sufixo
      1000: '1,00 K',
      1500: '1,50 K',
      15000: '15,0 K',
      150000: '150 K',
      999960: '1,00 M', // 999,96 K sobe para M
      1.5e6: '1,50 M',
      2.5e13: '25,0 T',
      1.5e15: '1,50 Qa',
      1.5e18: '1,50 Qi',
      1e33: '1,00 Dc',
      1e36: '1,00e36', // passou dos sufixos: científica
      -1500: '-1,50 K',
    };
    cases.forEach((input, expected) {
      test('$input -> $expected', () {
        expect(MoneyFormatter.number(input), expected);
      });
    });

    test('potências exatas de 1000 não erram o sufixo', () {
      for (var i = 1; i < MoneyFormatter.suffixes.length; i++) {
        final value = double.parse('1e${i * 3}');
        expect(MoneyFormatter.number(value), '1,00 ${MoneyFormatter.suffixes[i]}');
      }
    });

    test('NaN e infinito não quebram a UI', () {
      expect(MoneyFormatter.number(double.nan), '0');
      expect(MoneyFormatter.number(double.infinity), '∞');
    });
  });

  test('currency e rate', () {
    expect(MoneyFormatter.currency(const Money(1500)), r'R$ 1,50 K');
    expect(MoneyFormatter.rate(const Money(0.1)), r'R$ 0,1/s');
  });
}
