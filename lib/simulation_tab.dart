import 'package:flutter/material.dart';
import 'models.dart';
import 'dividend_models.dart';
import 'formatters.dart';
import 'common_widgets.dart';
import 'simulation_chart.dart';
import 'simulation_table.dart';
import 'simulation_scenario_panel.dart';
import 'simulation_goal_planner.dart';

export 'simulation_scenario_panel.dart';
export 'simulation_chart.dart';
export 'simulation_table.dart';
export 'simulation_goal_planner.dart';

class SimulationTab extends StatefulWidget {
  const SimulationTab({
    super.key,
    required this.storage,
    required this.currentValue,
    required this.projectedValue,
    required this.years,
    required this.gain,
    required this.annualReturn,
    required this.dividendYield,
    required this.monthlyContribution,
    required this.contributionGrowth,
    required this.projectionPoints,
    required this.targetAmount,
    required this.targetYears,
    required this.onAnnualReturnChanged,
    required this.onDividendYieldChanged,
    required this.onMonthlyContributionChanged,
    required this.onContributionGrowthChanged,
    required this.onYearsChanged,
    required this.onTargetAmountChanged,
    required this.onTargetYearsChanged,
    this.onDataRestored,
    this.holdings,
  });

  final StorageService storage;
  final VoidCallback? onDataRestored;
  final List<Holding>? holdings;
  final double currentValue;
  final double projectedValue;
  final int years;
  final double gain;
  final double annualReturn;
  final double dividendYield;
  final double monthlyContribution;
  final double contributionGrowth;
  final List<ProjectionPoint> projectionPoints;
  final double targetAmount;
  final int targetYears;
  final ValueChanged<double> onAnnualReturnChanged;
  final ValueChanged<double> onDividendYieldChanged;
  final ValueChanged<double> onMonthlyContributionChanged;
  final ValueChanged<double> onContributionGrowthChanged;
  final ValueChanged<int> onYearsChanged;
  final ValueChanged<double> onTargetAmountChanged;
  final ValueChanged<int> onTargetYearsChanged;

  @override
  State<SimulationTab> createState() => _SimulationTabState();
}

class _SimulationTabState extends State<SimulationTab> {
  bool _showGoalPlanner = false;

  Widget _buildModeToggle(bool isDark) {
    final accentEmerald =
        isDark ? const Color(0xFF237A67) : const Color(0xFF156152);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242424) : const Color(0xFFEDE9E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFE3DDD2),
          width: 0.8,
        ),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment:
                _showGoalPlanner ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                decoration: BoxDecoration(
                  color: accentEmerald,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: accentEmerald.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_showGoalPlanner) {
                      setState(() => _showGoalPlanner = false);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      '복리 시뮬레이션',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: !_showGoalPlanner
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: !_showGoalPlanner
                            ? Colors.white
                            : (isDark
                                ? Colors.grey[400]
                                : const Color(0xFF7A7265)),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!_showGoalPlanner) {
                      setState(() => _showGoalPlanner = true);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      '은퇴 목표 설정',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: _showGoalPlanner
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: _showGoalPlanner
                            ? Colors.white
                            : (isDark
                                ? Colors.grey[400]
                                : const Color(0xFF7A7265)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    double actualDividendYield = 0.0;
    double actualMonthlyDividend = 0.0;
    final bool hasHoldings = widget.holdings != null && widget.holdings!.isNotEmpty;
    if (hasHoldings) {
      final divData = calculateDividendData(
        holdings: widget.holdings!,
        lastExchangeRate: widget.storage.lastExchangeRate,
        applyTax: false,
      );
      actualMonthlyDividend = divData.annualTotal / 12;
      if (widget.currentValue > 0) {
        actualDividendYield =
            (divData.annualTotal / widget.currentValue) * 100;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.stacked_line_chart, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '웰스플로우',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                widget.storage.isAllProfilesMode
                                    ? '전체 프로필 합산 · 미래 자산 시뮬레이션'
                                    : '미래 자산 시뮬레이션',
                                style: TextStyle(
                                  color: isDark ? Colors.grey[400] : const Color(0xFF6E675E),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        HeaderActionButtons(
                          storage: widget.storage,
                          onDataRestored: widget.onDataRestored,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildModeToggle(isDark),
                    if (!_showGoalPlanner) ...[
                      const SizedBox(height: 16),
                      _Header(
                        currentValue: widget.currentValue,
                        projectedValue: widget.projectedValue,
                        years: widget.years,
                        gain: widget.gain,
                        dividendYield: widget.dividendYield,
                        projectionPoints: widget.projectionPoints,
                      ),
                      const SizedBox(height: 16),
                      ScenarioPanel(
                        annualReturn: widget.annualReturn,
                        dividendYield: widget.dividendYield,
                        actualDividendYield: actualDividendYield,
                        hasHoldings: hasHoldings,
                        monthlyContribution: widget.monthlyContribution,
                        contributionGrowth: widget.contributionGrowth,
                        years: widget.years,
                        onAnnualReturnChanged: widget.onAnnualReturnChanged,
                        onDividendYieldChanged: widget.onDividendYieldChanged,
                        onMonthlyContributionChanged: widget.onMonthlyContributionChanged,
                        onContributionGrowthChanged: widget.onContributionGrowthChanged,
                        onYearsChanged: widget.onYearsChanged,
                      ),
                      const SizedBox(height: 16),
                      ProjectionChart(points: widget.projectionPoints),
                      const SizedBox(height: 16),
                      ProjectionTable(
                        points: widget.projectionPoints,
                        dividendYield: widget.dividendYield,
                      ),
                      const SizedBox(height: 28),
                    ] else ...[
                      GoalPlannerView(
                        currentValue: widget.currentValue,
                        targetAmount: widget.targetAmount,
                        years: widget.years,
                        targetYears: widget.targetYears,
                        annualReturn: widget.annualReturn,
                        dividendYield: widget.dividendYield,
                        monthlyContribution: widget.monthlyContribution,
                        contributionGrowth: widget.contributionGrowth,
                        actualMonthlyDividend: actualMonthlyDividend,
                        onTargetAmountChanged: widget.onTargetAmountChanged,
                        onMonthlyContributionChanged: widget.onMonthlyContributionChanged,
                        onAnnualReturnChanged: widget.onAnnualReturnChanged,
                        onYearsChanged: widget.onYearsChanged,
                        onTargetYearsChanged: widget.onTargetYearsChanged,
                        onDividendYieldChanged: widget.onDividendYieldChanged,
                        onContributionGrowthChanged: widget.onContributionGrowthChanged,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.currentValue,
    required this.projectedValue,
    required this.years,
    required this.gain,
    required this.dividendYield,
    required this.projectionPoints,
  });

  final double currentValue;
  final double projectedValue;
  final int years;
  final double gain;
  final double dividendYield;
  final List<ProjectionPoint> projectionPoints;

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final targetYear = DateTime.now().year + years;

    final lastPoint =
        projectionPoints.isNotEmpty ? projectionPoints.last : null;
    final totalInvested = currentValue + (lastPoint?.cumulativeContribution ?? 0.0);
    final compoundProfit = projectedValue - totalInvested;
    final profitRate =
        totalInvested > 0 ? (compoundProfit / totalInvested) * 100.0 : 0.0;
    final multiple =
        totalInvested > 0 ? (projectedValue / totalInvested) : 0.0;
    final projectedMonthlyDiv = dividendYield > 0
        ? (projectedValue * (dividendYield / 100.0)) / 12.0
        : 0.0;

    final double principalShare = (projectedValue > 0 && compoundProfit > 0)
        ? (totalInvested / projectedValue).clamp(0.0, 1.0)
        : 1.0;
    final double profitShare = (1.0 - principalShare).clamp(0.0, 1.0);
    final bool isProfitPos = compoundProfit >= 0;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0E3E35), Color(0xFF15574B), Color(0xFF1C6E5F)]
              : const [Color(0xFF104D42), Color(0xFF166758), Color(0xFF1F806D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF115246)
                .withValues(alpha: isDark ? 0.42 : 0.26),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -36,
            right: -28,
            child: IgnorePointer(
              child: Container(
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$years년 후 예상 자산 ($targetYear년)',
                      style: const TextStyle(
                        color: Color(0xFFD6EBE6),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: _tabular,
                      ),
                    ),
                    if (totalInvested > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isProfitPos
                              ? '원금 대비 ${multiple.toStringAsFixed(1)}배'
                              : '${profitRate.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isProfitPos
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFFFCA5A5),
                            fontFeatures: _tabular,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatCurrencyFull(projectedValue),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.8,
                      fontFeatures: _tabular,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ── 원금 vs 복리 수익 비중 시각화 바 ──
                if (projectedValue > 0 && compoundProfit > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '투자 원금 ${(principalShare * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFBBDCD5),
                          fontFeatures: _tabular,
                        ),
                      ),
                      Text(
                        '복리 수익 ${(profitShare * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF86EFAC),
                          fontFeatures: _tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          Expanded(
                            flex: (principalShare * 1000).round().clamp(1, 1000),
                            child: Container(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          Expanded(
                            flex: (profitShare * 1000).round().clamp(1, 1000),
                            child: Container(
                              color: const Color(0xFF6EE7B7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else
                  const SizedBox(height: 6),

                // ── 하단 3칸 글래스 요약 바 ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PremiumMetricTile(
                          label: '총 투자원금',
                          value: formatCurrency(totalInvested),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      Expanded(
                        child: _PremiumMetricTile(
                          label: '순 복리수익',
                          value:
                              '${isProfitPos ? '+' : '-'}${formatCurrency(compoundProfit.abs())}',
                          valueColor: isProfitPos
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFCA5A5),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      Expanded(
                        child: _PremiumMetricTile(
                          label: dividendYield > 0 ? '예상 월배당' : '총 수익률',
                          value: dividendYield > 0
                              ? formatCurrency(projectedMonthlyDiv)
                              : '${isProfitPos ? '+' : ''}${profitRate.toStringAsFixed(1)}%',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumMetricTile extends StatelessWidget {
  const _PremiumMetricTile({
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFBBDCD5),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
