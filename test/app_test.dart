import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehala_exchange/calculator.dart';
import 'package:rehala_exchange/main.dart';
import 'package:rehala_exchange/storage.dart';

class MemoryStore implements RatesStore {
  CalculatorState state = CalculatorState.fresh();
  bool fail = false;
  @override
  Future<CalculatorState> load() async => state;
  @override
  Future<void> save(CalculatorState value) async {
    if (fail) throw Exception('storage unavailable');
    state = value;
  }
}

void main() {
  testWidgets('RTL, live calculation and valid-only persistence', (
    tester,
  ) async {
    final store = MemoryStore();
    await tester.pumpWidget(RehalaApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('شركة الرحالة للصرافة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('profit')))),
      TextDirection.rtl,
    );
    await tester.enterText(find.byKey(const Key('profit')), '٥٠');
    await tester.pumpAndSettle();
    expect(find.text('5%'), findsOneWidget);
    expect(store.state.profit, '50');
    await tester.enterText(find.byKey(const Key('profit')), '1000');
    await tester.pumpAndSettle();
    expect(store.state.profit, '50');
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('copy'))).onPressed,
      isNull,
    );
  });

  testWidgets('preset, clipboard, reset cancellation and confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final store = MemoryStore();
    await tester.pumpWidget(RehalaApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50 د.ل'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('copy')));
    await tester.pumpAndSettle();
    expect(copied, contains('الربح لكل 1000 د.ل: 50'));
    await tester.tap(find.byKey(const Key('reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(store.state.profit, '50');
    await tester.tap(find.byKey(const Key('reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('استعادة'));
    await tester.pumpAndSettle();
    expect(store.state.profit, '20');
  });

  testWidgets(
    'small phone and large text fit without overflow; save failure is visible',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..fail = true;
      await tester.pumpWidget(
        RehalaApp(store: store, textScaler: const TextScaler.linear(1.8)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profit')), '30');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('status')));
      expect(find.textContaining('تعذر الحفظ'), findsOneWidget);
    },
  );
}
