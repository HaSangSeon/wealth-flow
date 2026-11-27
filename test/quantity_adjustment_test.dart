import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wealth_flow/models.dart';
import 'package:wealth_flow/dividend_models.dart';
import 'package:wealth_flow/quantity_adjustment_sheet.dart';

Holding sample() => Holding(
      name: '테스트 주식',
      symbol: 'TEST',
      type: AssetType.usStock,
      account: AccountType.general,
      quantity: 10.25,
      price: 14000,
      originalPrice: 10,
      currency: 'USD',
      dividends: [30, 60]
          .map((days) => <String, dynamic>{
                'amount': 1.0,
                'date': DateTime.now()
                        .subtract(Duration(days: days))
                        .millisecondsSinceEpoch ~/
                    1000,
              })
          .toList(),
    );

void main() {
  test(
      'fractional changes preserve market data and update valuation and dividend totals',
      () {
    final original = sample();
    final bought = applyQuantityChange(original, 0.75);
    expect(original.quantity, 10.25);
    expect(bought.quantity, 11);
    expect(bought.value, 154000);
    expect(bought.originalPrice, original.originalPrice);
    expect(bought.currency, original.currency);
    expect(bought.account, original.account);
    expect(bought.dividends, original.dividends);
    final result = calculateDividendData(
        holdings: [bought], lastExchangeRate: 1400, applyTax: false);
    expect(result.annualTotal, 11 * 12 * 1400);
    final sold = applyQuantityChange(bought, -11);
    expect(sold.quantity, 0);
    expect(sold.value, 0);
    expect(
        calculateDividendData(
                holdings: [sold], lastExchangeRate: 1400, applyTax: false)
            .annualTotal,
        0);
  });

  test('overselling and invalid amounts cannot change holdings', () {
    for (final delta in [-10.26, 0.0, double.nan, double.infinity]) {
      expect(() => applyQuantityChange(sample(), delta), throwsArgumentError);
    }
  });

  testWidgets('stepper buttons and full-sale button adjust quantity cleanly',
      (tester) async {
    double? result;
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Builder(builder: (context) {
      return TextButton(
          onPressed: () async {
            result = await showModalBottomSheet<double>(
                context: context,
                isScrollControlled: true,
                builder: (_) => QuantityAdjustmentSheet(holding: sample()));
          },
          child: const Text('열기'));
    }))));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    // + 버튼을 누르면 10.25 -> 11.25 (+1주 추가 매수)
    await tester.tap(find.byKey(const ValueKey('stepper_plus')));
    await tester.pumpAndSettle();
    expect(find.text('보유 10.25주 → 반영 후 11.25주'), findsOneWidget);
    expect(find.text('+1주 매수 반영'), findsOneWidget);

    // 전량 매도를 누르면 0주로 변경되고 -10.25 반환
    await tester.tap(find.text('전량 매도'));
    await tester.pumpAndSettle();
    expect(find.text('보유 10.25주 → 반영 후 0주'), findsOneWidget);
    await tester.tap(find.text('10.25주 매도 반영'));
    await tester.pumpAndSettle();
    expect(result, -10.25);
  });
}
