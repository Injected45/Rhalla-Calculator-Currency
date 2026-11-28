import 'dart:convert';

class Currency {
  const Currency(this.name, this.code, this.rate, this.inverse);
  final String name;
  final String code;
  final String rate;
  final bool inverse;
}

const currencies = [
  Currency('🇳🇬 نيجيريا', 'NGN', '76', true),
  Currency('🇹🇳 تونس', 'TND', '0.295', false),
  Currency('🇸🇩 السودان', 'SDG', '1.196', true),
  Currency('🇹🇩 تشاد', 'XAF', '81', true),
  Currency('🇲🇦 المغرب', 'MAD', '0.98', true),
  Currency('🇩🇿 الجزائر', 'DZD', '2.475', false),
  Currency('🇸🇳 السنغال', 'XOF', '170', true),
  Currency('🇬🇭 غانا', 'GHS', '1.15', false),
  Currency('🇳🇪 النيجر', 'XOF', '170', true),
];

String normalize(String value) => value
    .trim()
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
      final code = m[0]!.codeUnitAt(0);
      return '${code - (code >= 1776 ? 1776 : 1632)}';
    })
    .replaceAll(RegExp('[٫,]'), '.');

double? parseNumber(String value) {
  final s = normalize(value);
  if (!RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$').hasMatch(s)) return null;
  final n = double.tryParse(s);
  return n != null && n.isFinite ? n : null;
}

bool validProfit(String value) {
  final n = parseNumber(value);
  return n != null && n >= 0 && n < 1000;
}

bool validRate(String value) {
  final n = parseNumber(value);
  return n != null && n > 0;
}

double? sale(String rate, String profit, bool inverse) {
  if (!validRate(rate) || !validProfit(profit)) return null;
  final k = 1 - parseNumber(profit)! / 1000;
  final result = inverse ? parseNumber(rate)! / k : parseNumber(rate)! * k;
  return result.isFinite && result > 0 ? result : null;
}

String formatNumber(double? n) {
  if (n == null || !n.isFinite) return '—';
  final fixed = n.toStringAsFixed(8);
  final s = fixed.contains('e')
      ? fixed
      : fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  if (n > 0 && double.tryParse(s) == 0) return n.toStringAsPrecision(8);
  return s.isEmpty ? '0' : s;
}

class CalculatorState {
  CalculatorState(this.profit, List<String> rates)
    : rates = List.unmodifiable(rates);
  factory CalculatorState.fresh() =>
      CalculatorState('20', currencies.map((c) => c.rate).toList());
  final String profit;
  final List<String> rates;

  bool get valid =>
      rates.length == currencies.length &&
      validProfit(profit) &&
      rates.asMap().entries.every(
        (e) => sale(e.value, profit, currencies[e.key].inverse) != null,
      );

  String encode() => jsonEncode({'profit': profit, 'rates': rates});

  static CalculatorState? decode(String? raw) {
    try {
      if (raw == null) return null;
      final data = jsonDecode(raw);
      if (data is! Map || data['profit'] is! String || data['rates'] is! List) {
        return null;
      }
      final state = CalculatorState(
        data['profit'] as String,
        (data['rates'] as List).cast<String>(),
      );
      return state.valid ? state : null;
    } catch (_) {
      return null;
    }
  }

  String copyText() => [
    'شركة الرحالة للصرافة والخدمات المالية',
    'الربح لكل 1000 د.ل: $profit د.ل',
    'الدولة | سعر الشراء | سعر البيع',
    for (var i = 0; i < currencies.length; i++)
      '${currencies[i].name} | ${rates[i]} | ${formatNumber(sale(rates[i], profit, currencies[i].inverse))}',
  ].join('\n');
}
