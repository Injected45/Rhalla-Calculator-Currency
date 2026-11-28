import 'package:shared_preferences/shared_preferences.dart';
import 'calculator.dart';

abstract interface class RatesStore {
  Future<CalculatorState> load();
  Future<void> save(CalculatorState state);
}

class LocalRatesStore implements RatesStore {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static const key = 'rehala.trade.rates.v1';
  @override
  Future<CalculatorState> load() async =>
      CalculatorState.decode(await _preferences.getString(key)) ??
      CalculatorState.fresh();
  @override
  Future<void> save(CalculatorState state) async {
    if (!state.valid) throw ArgumentError('Invalid calculator state');
    await _preferences.setString(key, state.encode());
  }
}
