import 'dart:math' as math;

/// Quantia de dinheiro do jogo (R$).
///
/// É um `extension type` sobre `double`: em tempo de execução é só um `double`
/// (custo zero), mas o compilador trata `Money` como um tipo próprio. Isso
/// obriga todo o código a passar por esta API, então trocar a representação
/// por mantissa + expoente no futuro é mudar este arquivo, não o jogo todo.
///
/// Por que `double` e não `int`: `int` estoura em ~9,2e18 e a camada Endgame
/// passa de 1e20. `double` vai até ~1,8e308. O custo aceito é a perda de
/// precisão ao somar um valor pequeno a um enorme (1e20 + 1 == 1e20), o que
/// não aparece na tela porque mostramos 3 algarismos significativos.
extension type const Money(double value) {
  static const Money zero = Money(0.0);

  Money operator +(Money other) => Money(value + other.value);
  Money operator -(Money other) => Money(value - other.value);
  Money operator *(num factor) => Money(value * factor);
  Money operator /(num divisor) => Money(value / divisor);

  /// Razão entre duas quantias (ex.: custo / produção = segundos de payback).
  double ratio(Money other) => value / other.value;

  bool operator <(Money other) => value < other.value;
  bool operator <=(Money other) => value <= other.value;
  bool operator >(Money other) => value > other.value;
  bool operator >=(Money other) => value >= other.value;

  bool get isPositive => value > 0;

  static Money max(Money a, Money b) => a.value >= b.value ? a : b;
  static Money min(Money a, Money b) => a.value <= b.value ? a : b;
}

/// Formata números grandes com sufixos curtos, no padrão pt-BR (vírgula).
///
/// 1.500 -> "1,50 K"; 2,5e13 -> "25,0 T"; acima de "Dc" (1e33) usa notação
/// científica ("1,23e45").
abstract final class MoneyFormatter {
  static const List<String> suffixes = [
    '', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No', 'Dc', //
  ];

  /// "R$ 1,50 K"
  static String currency(Money m) => 'R\$ ${number(m.value)}';

  /// "R$ 1,50 K/s"
  static String rate(Money perSecond) => '${currency(perSecond)}/s';

  static String number(double v) {
    if (v.isNaN) return '0';
    if (v.isInfinite) return v > 0 ? '∞' : '-∞';
    final negative = v < 0;
    final a = v.abs();
    final body = a < 999.5 ? _small(a) : _large(a);
    return negative ? '-$body' : body;
  }

  static String _small(double a) {
    if (a >= 100) return a.toStringAsFixed(0);
    final s = a.toStringAsFixed(1);
    final trimmed = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
    return trimmed.replaceAll('.', ',');
  }

  static String _large(double a) {
    var group = (math.log(a) / math.ln10 / 3).floor();
    // log em ponto flutuante pode errar por um em potências exatas de 1000.
    while (group > 1 && a < _pow1000(group)) {
      group--;
    }
    while (a >= _pow1000(group + 1)) {
      group++;
    }
    if (group < 1) group = 1;

    var mantissa = a / _pow1000(group);
    var text = _fixed(mantissa);
    // 999,96 K arredonda para "1000" -> sobe para "1,00 M".
    if (double.parse(text) >= 1000) {
      group++;
      mantissa = a / _pow1000(group);
      text = _fixed(mantissa);
    }
    if (group >= suffixes.length) return _scientific(a);
    return '${text.replaceAll('.', ',')} ${suffixes[group]}';
  }

  // 1000.0 (double) e não 1000 (int): `math.pow` com dois ints devolve int,
  // que estoura em 9,2e18 e dava loop infinito acima de 1e21.
  static double _pow1000(int group) => math.pow(1000.0, group).toDouble();

  static String _fixed(double m) {
    if (m < 10) return m.toStringAsFixed(2);
    if (m < 100) return m.toStringAsFixed(1);
    return m.toStringAsFixed(0);
  }

  static String _scientific(double a) {
    // "1.23e+45" -> "1,23e45"
    final raw = a.toStringAsExponential(2);
    final parts = raw.split('e');
    final exponent = int.parse(parts[1]);
    return '${parts[0].replaceAll('.', ',')}e$exponent';
  }
}
