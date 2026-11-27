import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wealth_flow/models.dart';
import 'package:wealth_flow/simulation_goal_planner.dart';

void main() {
  testWidgets('1. 배당률이 0%일 때 주가상승률이나 4%로 대체하지 않고 은퇴 월배당 0원 표시',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalPlannerView(
              currentValue: 100000000,
              targetAmount: 1000000000,
              years: 15,
              annualReturn: 7.0,
              dividendYield: 0.0,
              monthlyContribution: 1000000,
              contributionGrowth: 0.0,
              onTargetAmountChanged: (_) {},
              onMonthlyContributionChanged: (_) {},
              onAnnualReturnChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('은퇴 예상 월 배당금: 0원 (배당률 0.0% · 배당 없음)'), findsOneWidget);
    expect(find.text('은퇴 목표 월배당 0원'), findsOneWidget);
    expect(find.text('(배당률 0.0%)'), findsOneWidget);
    expect(find.textContaining('예상 달성률 '), findsOneWidget);
    expect(find.textContaining('배당률 7.0%'), findsNothing);
    expect(find.textContaining('배당률 4.0%'), findsNothing);
  });

  testWidgets('2. 현재 자산과 월 납입액이 모두 0원일 때 달성 불가능한 10년 연장안을 제안하지 않음',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalPlannerView(
              currentValue: 0,
              targetAmount: 1000000000,
              years: 15,
              annualReturn: 7.0,
              dividendYield: 0.0,
              monthlyContribution: 0,
              contributionGrowth: 0.0,
              onTargetAmountChanged: (_) {},
              onMonthlyContributionChanged: (_) {},
              onAnnualReturnChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('목표 기간 연장안'), findsNothing);
    expect(find.text('수익률 향상안'), findsNothing);
    // 월 저축액 증액안은 유효하므로 표시됨
    expect(find.text('월 저축액 증액안'), findsOneWidget);
  });

  testWidgets('3. 50년 초과(예: 60년 필요)일 때 기간 연장안을 제안하지 않고 50년 이내일 때만 정확히 적용',
      (tester) async {
    // 1천만 원, 월 10만 원, 연 3%, 목표 10억 원 -> 50년 뒤에도 약 1.8억 원으로 미달 (50년 초과 필요)
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalPlannerView(
              currentValue: 10000000,
              targetAmount: 1000000000,
              years: 15,
              annualReturn: 3.0,
              dividendYield: 0.0,
              monthlyContribution: 100000,
              contributionGrowth: 0.0,
              onTargetAmountChanged: (_) {},
              onMonthlyContributionChanged: (_) {},
              onAnnualReturnChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('목표 기간 연장안'), findsNothing);

    // 50년 이내 달성 가능한 케이스 -> 적용 시 제안한 기간이 그대로 반영되고 목표 달성
    int? appliedYears;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalPlannerView(
              currentValue: 100000000,
              targetAmount: 1000000000,
              years: 15,
              annualReturn: 7.0,
              dividendYield: 2.0,
              monthlyContribution: 1000000,
              contributionGrowth: 0.0,
              onTargetAmountChanged: (_) {},
              onMonthlyContributionChanged: (_) {},
              onAnnualReturnChanged: (_) {},
              onYearsChanged: (y) => appliedYears = y,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('목표 기간 연장안'), findsOneWidget);

    // 두 번째 '적용' 버튼(목표 기간 연장안) 탭
    final applyButtons = find.text('적용');
    await tester.ensureVisible(applyButtons.at(1));
    await tester.pumpAndSettle();
    await tester.tap(applyButtons.at(1));
    await tester.pumpAndSettle();

    expect(appliedYears, isNotNull);
    expect(appliedYears!, lessThanOrEqualTo(50));
    final achieved = calculateCompoundFutureValue(
      initialAsset: 100000000,
      monthlyContribution: 1000000,
      annualReturnPercent: 7.0,
      dividendYieldPercent: 2.0,
      contributionGrowthPercent: 0.0,
      years: appliedYears!,
    );
    expect(achieved, greaterThanOrEqualTo(1000000000));
  });

  testWidgets('4. 연 수익률 -10%, 50년, 목표 10억 원에서도 저축액 증액안 적용 시 목표 10억 원 이상 달성',
      (tester) async {
    double? appliedMonthly;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalPlannerView(
              currentValue: 0,
              targetAmount: 1000000000,
              years: 50,
              annualReturn: -10.0,
              dividendYield: 0.0,
              monthlyContribution: 0,
              contributionGrowth: 0.0,
              onTargetAmountChanged: (_) {},
              onMonthlyContributionChanged: (v) => appliedMonthly = v,
              onAnnualReturnChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('월 저축액 증액안'), findsOneWidget);
    final applyButton = find.text('적용').first;
    await tester.ensureVisible(applyButton);
    await tester.pumpAndSettle();
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    expect(appliedMonthly, isNotNull);
    final achieved = calculateCompoundFutureValue(
      initialAsset: 0,
      monthlyContribution: appliedMonthly!,
      annualReturnPercent: -10.0,
      dividendYieldPercent: 0.0,
      contributionGrowthPercent: 0.0,
      years: 50,
    );
    expect(achieved, greaterThanOrEqualTo(1000000000));
  });
}
