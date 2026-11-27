import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';
import 'formatters.dart';

const _tableTabular = [FontFeature.tabularFigures()];

class ProjectionTable extends StatefulWidget {
  const ProjectionTable({
    super.key,
    required this.points,
    this.dividendYield = 0.0,
  });

  final List<ProjectionPoint> points;
  final double dividendYield;

  @override
  State<ProjectionTable> createState() => _ProjectionTableState();
}

class _ProjectionTableState extends State<ProjectionTable> {
  bool _showAllYears = false;

  /// 자산 마일스톤(1억/3억/5억/10억/20억/50억 돌파 & 복리 수익 역전) 계산
  Map<int, String> _computeMilestones(
    List<ProjectionPoint> yearlyPoints,
    double initialAsset,
  ) {
    final milestones = <int, String>{};
    const amountTargets = <(double, String)>[
      (100000000.0, '1억 돌파'),
      (300000000.0, '3억 돌파'),
      (500000000.0, '5억 돌파'),
      (1000000000.0, '10억 돌파'),
      (2000000000.0, '20억 돌파'),
      (5000000000.0, '50억 돌파'),
    ];

    final crossedTargets = <double>{
      for (final (target, _) in amountTargets)
        if (initialAsset >= target) target,
    };
    bool crossedSnowball = false;

    for (final p in yearlyPoints) {
      final totalInvested = initialAsset + p.cumulativeContribution;
      final profit = p.total - totalInvested;

      String? highestNewBadge;
      for (final (target, label) in amountTargets) {
        if (!crossedTargets.contains(target) && p.total >= target) {
          crossedTargets.add(target);
          highestNewBadge = label;
        }
      }

      final isSnowballCross =
          !crossedSnowball && totalInvested > 0 && profit >= totalInvested;
      if (isSnowballCross) {
        crossedSnowball = true;
      }

      if (highestNewBadge != null) {
        milestones[p.year] = highestNewBadge;
      } else if (isSnowballCross) {
        milestones[p.year] = '복리 역전';
      }
    }
    return milestones;
  }

  List<ProjectionPoint> _selectDisplayPoints(
    List<ProjectionPoint> yearlyPoints,
    Map<int, String> milestones,
  ) {
    if (_showAllYears || yearlyPoints.length <= 10) {
      return yearlyPoints;
    }
    final lastYear = yearlyPoints.last.year;
    final selected = <ProjectionPoint>[];
    for (final p in yearlyPoints) {
      final isKeyStep = p.year == 1 ||
          p.year == 3 ||
          p.year % 5 == 0 ||
          p.year == lastYear ||
          milestones.containsKey(p.year);
      if (isKeyStep) {
        selected.add(p);
      }
    }
    return selected;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final accentEmerald =
        isDark ? const Color(0xFF237A67) : const Color(0xFF156152);
    final positiveColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF176B5B);
    final negativeColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFD9534F);
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final rowBg = isDark ? const Color(0xFF252525) : const Color(0xFFF8F6F1);
    final borderColor =
        isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE5E0D7);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    if (widget.points.length < 2) return const SizedBox.shrink();

    final initialAsset = widget.points.first.total;
    final yearlyPoints = widget.points.where((p) => p.year > 0).toList();
    if (yearlyPoints.isEmpty) return const SizedBox.shrink();

    final milestones = _computeMilestones(yearlyPoints, initialAsset);
    final displayPoints = _selectDisplayPoints(yearlyPoints, milestones);
    final maxTotal = yearlyPoints.map((p) => p.total).reduce(math.max);
    final safeMaxTotal = maxTotal <= 0 ? 1.0 : maxTotal;
    final baseYear = DateTime.now().year;

    // 복리 역전(수익 >= 원금) 최초 달성 연차 찾기
    int? snowballYear;
    for (final p in yearlyPoints) {
      final invested = initialAsset + p.cumulativeContribution;
      if (invested > 0 && (p.total - invested) >= invested) {
        snowballYear = p.year;
        break;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. 헤더 + 핵심/전체 토글 ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.timeline_rounded,
                      size: 16,
                      color: isDark ? const Color(0xFF34D399) : primaryColor,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '연차별 스노우볼 성장표',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark ? Colors.white : const Color(0xFF1A1A1A),
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        '원금과 복리 수익이 쌓이는 연도별 변화',
                        style: TextStyle(
                          fontSize: 11,
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (yearlyPoints.length > 10)
                Container(
                  height: 30,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF282828)
                        : const Color(0xFFF2EFE9),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: borderColor, width: 0.7),
                  ),
                  child: Row(
                    children: [
                      _buildViewChip(
                        label: '핵심',
                        selected: !_showAllYears,
                        accent: accentEmerald,
                        muted: mutedText,
                        onTap: () => setState(() => _showAllYears = false),
                      ),
                      const SizedBox(width: 2),
                      _buildViewChip(
                        label: '전체',
                        selected: _showAllYears,
                        accent: accentEmerald,
                        muted: mutedText,
                        onTap: () => setState(() => _showAllYears = true),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // ── 2. 스노우볼 역전 포인트 배너 (해당 시 표시) ──
          if (snowballYear != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: positiveColor.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: positiveColor.withValues(alpha: 0.25),
                  width: 0.7,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: positiveColor,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '$snowballYear년차(${baseYear + snowballYear}년)부터 복리 수익이 누적 원금을 추월합니다!',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFFA7F3D0) : positiveColor,
                        fontFeatures: _tableTabular,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── 3. 막대 범례 ──
          Row(
            children: [
              _legendDot(
                color: isDark
                    ? const Color(0xFF5A5A5A)
                    : const Color(0xFFC5BEB2),
                label: '누적 원금',
                muted: mutedText,
              ),
              const SizedBox(width: 12),
              _legendDot(
                color: positiveColor,
                label: '복리 수익',
                muted: mutedText,
              ),
              const Spacer(),
              if (widget.dividendYield > 0)
                Text(
                  '배당률 ${widget.dividendYield.toStringAsFixed(1)}% 기준',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: mutedText,
                    fontFeatures: _tableTabular,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // ── 4. 가로 스크롤 없는 모바일 최적화 연차별 성장 카드 리스트 ──
          Container(
            decoration: BoxDecoration(
              color: rowBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF303030)
                    : const Color(0xFFECE7DD),
                width: 0.7,
              ),
            ),
            child: Column(
              children: List.generate(displayPoints.length, (idx) {
                final p = displayPoints[idx];
                final totalInvested = initialAsset + p.cumulativeContribution;
                final profit = p.total - totalInvested;
                final returnRate =
                    totalInvested > 0 ? (profit / totalInvested) * 100 : 0.0;
                final monthlyDiv = widget.dividendYield > 0
                    ? (p.total * (widget.dividendYield / 100.0)) / 12.0
                    : 0.0;
                final badge = milestones[p.year];
                final isLast = idx == displayPoints.length - 1;
                final isPos = profit >= 0;

                // 전체 최대 자산 대비 해당 연차 바 길이 + 원금/수익 비율
                final double barFraction =
                    (p.total / safeMaxTotal).clamp(0.04, 1.0);
                final double investedInBar = (p.total > 0 && profit > 0)
                    ? (totalInvested / p.total).clamp(0.0, 1.0)
                    : 1.0;

                return Column(
                  children: [
                    if (idx > 0)
                      Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 14,
                        thickness: 0.6,
                        color: borderColor,
                      ),
                    Container(
                      decoration: BoxDecoration(
                        color: isLast
                            ? positiveColor.withValues(
                                alpha: isDark ? 0.12 : 0.06)
                            : Colors.transparent,
                        borderRadius: BorderRadius.vertical(
                          top: idx == 0
                              ? const Radius.circular(14)
                              : Radius.zero,
                          bottom: isLast
                              ? const Radius.circular(14)
                              : Radius.zero,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1행: 연차 + 실제 연도 + 마일스톤 뱃지 | 총 예상 자산
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: isLast
                                      ? accentEmerald
                                      : (isDark
                                          ? const Color(0xFF333333)
                                          : const Color(0xFFEAE5DC)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${p.year}년차',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isLast
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.grey[200]
                                            : const Color(0xFF3B3630)),
                                    fontFeatures: _tableTabular,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${baseYear + p.year}년',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: mutedText,
                                  fontFeatures: _tableTabular,
                                ),
                              ),
                              if (badge != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD99416)
                                        .withValues(alpha: isDark ? 0.22 : 0.14),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    badge,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFFFBBF24)
                                          : const Color(0xFFB4690E),
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                formatCurrency(p.total),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1A1A1A),
                                  fontFeatures: _tableTabular,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // 2행: 스노우볼 스택 막대 (누적 원금 vs 복리 수익)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final filledWidth =
                                  constraints.maxWidth * barFraction;
                              final principalWidth =
                                  filledWidth * investedInBar;
                              final profitWidth =
                                  math.max(0.0, filledWidth - principalWidth);
                              return Container(
                                height: 6,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF323232)
                                      : const Color(0xFFE9E4DA),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: principalWidth,
                                          height: 6,
                                          color: isPos
                                              ? (isDark
                                                  ? const Color(0xFF666666)
                                                  : const Color(0xFFC5BEB2))
                                              : negativeColor
                                                  .withValues(alpha: 0.7),
                                        ),
                                        if (profitWidth > 0)
                                          Container(
                                            width: profitWidth,
                                            height: 6,
                                            color: positiveColor,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 7),

                          // 3행: 원금 & 예상 월배당 | 순 복리 수익 (수익률)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  widget.dividendYield > 0
                                      ? '원금 ${formatCurrency(totalInvested)} · 월배당 ${formatCurrency(monthlyDiv)}'
                                      : '누적 원금 ${formatCurrency(totalInvested)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: mutedText,
                                    fontFeatures: _tableTabular,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${isPos ? '+' : '-'}${formatCurrency(profit.abs())} (${isPos ? '+' : ''}${returnRate.toStringAsFixed(1)}%)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: isPos ? positiveColor : negativeColor,
                                  fontFeatures: _tableTabular,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),

          // ── 5. 접혀 있을 때 전체 연차 펼치기 버튼 ──
          if (yearlyPoints.length > 10 && !_showAllYears) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => setState(() => _showAllYears = true),
                style: TextButton.styleFrom(
                  backgroundColor: rowBg,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: BorderSide(color: borderColor, width: 0.7),
                  ),
                ),
                child: Text(
                  '전체 ${yearlyPoints.length}년차 모두 펼치기',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? const Color(0xFF34D399) : primaryColor,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildViewChip({
    required String label,
    required bool selected,
    required Color accent,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(6.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? Colors.white : muted,
          ),
        ),
      ),
    );
  }

  Widget _legendDot({
    required Color color,
    required String label,
    required Color muted,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ],
    );
  }
}
