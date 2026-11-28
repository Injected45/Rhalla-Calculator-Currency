import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'calculator.dart';
import 'storage.dart';

const green = Color(0xFF00664F);
const gold = Color(0xFFCDA54C);
const ink = Color(0xFF173B31);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(RehalaApp(store: LocalRatesStore()));
}

class RehalaApp extends StatelessWidget {
  const RehalaApp({super.key, required this.store, this.textScaler});
  final RatesStore store;
  final TextScaler? textScaler;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'حاسبة الرحالة للعملات التجارية',
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
      scaffoldBackgroundColor: const Color(0xFFEEF5F1),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF8CAE9F)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: gold, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: green,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: green),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
    ),
    builder: (context, child) => textScaler == null
        ? child!
        : MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
    home: CalculatorPage(store: store),
  );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key, required this.store});
  final RatesStore store;
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _profit = TextEditingController();
  final _rates = List.generate(
    currencies.length,
    (_) => TextEditingController(),
  );
  bool _loading = true;
  String _status = '';
  String? _fallback;
  int _revision = 0;
  Future<void> _writes = Future.value();
  CalculatorState get _current => CalculatorState(
    normalize(_profit.text),
    _rates.map((c) => normalize(c.text)).toList(),
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var state = CalculatorState.fresh();
    var message = 'الأسعار الأصلية مرجعية وليست أسعار السوق الحالية.';
    try {
      state = await widget.store.load();
    } catch (_) {
      message = 'تعذر قراءة الحفظ المحلي؛ تم عرض الأسعار الأصلية.';
    }
    if (!mounted) return;
    _populate(state);
    setState(() {
      _loading = false;
      _status = message;
    });
  }

  void _populate(CalculatorState state) {
    _profit.text = state.profit;
    for (var i = 0; i < _rates.length; i++) {
      _rates[i].text = state.rates[i];
    }
  }

  void _changed() {
    final revision = ++_revision;
    final snapshot = _current;
    setState(() {
      _fallback = null;
      _status = snapshot.valid
          ? 'جارٍ الحفظ محليًا…'
          : 'صحح القيم غير الصالحة؛ آخر بيانات صحيحة محفوظة.';
    });
    if (!snapshot.valid) return;
    // Serial writes prevent a slower previous edit from replacing a newer one.
    _writes = _writes.then((_) async {
      String message;
      try {
        await widget.store.save(snapshot);
        message = '✓ تم حفظ التعديلات محليًا';
      } catch (_) {
        message = 'تعذر الحفظ المحلي على هذا الجهاز؛ يمكنك نسخ الجدول.';
      }
      if (mounted && revision == _revision) setState(() => _status = message);
    });
  }

  Future<void> _copy() async {
    final state = _current;
    if (!state.valid) return;
    final revision = _revision;
    final text = state.copyText();
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted && revision == _revision) {
        setState(() => _status = '✓ تم نسخ الجدول');
      }
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() {
          _fallback = text;
          _status = 'حدد النص وانسخه يدويًا.';
        });
      }
    }
  }

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استعادة الأسعار الأصلية'),
        content: const Text('استعادة جميع الأسعار الأصلية والربح 20 د.ل؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _populate(CalculatorState.fresh());
      _changed();
    }
  }

  @override
  void dispose() {
    _profit.dispose();
    for (final controller in _rates) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _panel(Widget child) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFD5E3DC)),
    ),
    child: child,
  );

  Widget _numberInput(
    TextEditingController controller,
    String label,
    Key key,
    bool valid,
  ) => Semantics(
    label: label,
    child: TextField(
      key: key,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 16,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (_) => _changed(),
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        errorText: valid ? null : 'قيمة غير صالحة',
        errorMaxLines: 2,
      ),
    ),
  );

  Widget _summary(String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6F0),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(label, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              color: green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profitOk = validProfit(_profit.text);
    final p = parseNumber(_profit.text);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 748),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: green,
                      border: Border.all(color: gold, width: 2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          'شركة الرحالة للصرافة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'حاسبة أسعار العملات التجارية',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFF5D58B),
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'AL REHALA EXCHANGE',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: Color(0xFFF5D58B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'الربح لكل 1,000 د.ل',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _numberInput(
                          _profit,
                          'الربح لكل 1,000 د.ل',
                          const Key('profit'),
                          profitOk,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final preset in [10, 20, 30, 50])
                              OutlinedButton(
                                onPressed: () {
                                  _profit.text = '$preset';
                                  _changed();
                                },
                                child: Text('$preset د.ل'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _summary(
                              'هامش الربح',
                              profitOk ? '${formatNumber(p! / 10)}%' : '—',
                            ),
                            const SizedBox(width: 12),
                            _summary(
                              'التكلفة لكل 1,000 د.ل',
                              profitOk ? '${formatNumber(1000 - p!)} د.ل' : '—',
                            ),
                          ],
                        ),
                        if (!profitOk)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                              'أدخل ربحًا من صفر إلى أقل من 1000 د.ل.',
                              style: TextStyle(color: Color(0xFFB42318)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final largeText =
                                MediaQuery.textScalerOf(context).scale(14) > 20;
                            final width = largeText ? 580.0 : 280.0;
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SizedBox(
                                width: constraints.maxWidth < width
                                    ? width
                                    : constraints.maxWidth,
                                child: Table(
                                  defaultVerticalAlignment:
                                      TableCellVerticalAlignment.middle,
                                  columnWidths: const {
                                    0: FlexColumnWidth(1.1),
                                    1: FlexColumnWidth(),
                                    2: FlexColumnWidth(1.1),
                                  },
                                  children: [
                                    TableRow(
                                      decoration: const BoxDecoration(
                                        color: green,
                                      ),
                                      children: [
                                        for (final title in [
                                          'الدولة',
                                          'سعر الشراء',
                                          'سعر البيع',
                                        ])
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 3,
                                            ),
                                            child: Text(
                                              title,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    for (var i = 0; i < currencies.length; i++)
                                      TableRow(
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              color: Color(0xFFE0E9E4),
                                            ),
                                          ),
                                        ),
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(currencies[i].name),
                                                Text(
                                                  currencies[i].code,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF526B61),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 4,
                                            ),
                                            child: _numberInput(
                                              _rates[i],
                                              'سعر شراء ${currencies[i].name}',
                                              Key('rate-$i'),
                                              validRate(_rates[i].text),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Text(
                                              formatNumber(
                                                sale(
                                                  _rates[i].text,
                                                  _profit.text,
                                                  currencies[i].inverse,
                                                ),
                                              ),
                                              textAlign: TextAlign.center,
                                              textDirection: TextDirection.ltr,
                                              style: const TextStyle(
                                                color: green,
                                                fontWeight: FontWeight.bold,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              key: const Key('copy'),
                              onPressed: _current.valid ? _copy : null,
                              child: const Text('نسخ جدول الأسعار'),
                            ),
                            OutlinedButton(
                              key: const Key('reset'),
                              onPressed: _reset,
                              child: const Text('استعادة الأسعار الأصلية'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _status,
                            key: const Key('status'),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        if (_fallback != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: SelectableText(_fallback!),
                          ),
                        const SizedBox(height: 8),
                        const Text(
                          'تحفظ التعديلات الصحيحة تلقائيًا على هذا الجهاز.\nالأسعار الأصلية مرجعية وليست أسعار السوق الحالية.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF526B61),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'الحاسبة مستقلة ولا ترسل البيانات إلى أي خادم.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Color(0xFF526B61)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
