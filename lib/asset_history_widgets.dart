import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'asset_history.dart';
import 'formatters.dart';
import 'models.dart';

const _tabularFigures = [FontFeature.tabularFigures()];

/// '내 자산' 총자산 카드 하단에 표시되는 월별 자산 기록·변화 카드
class MonthlyAssetHistoryCard extends StatelessWidget {
  const MonthlyAssetHistoryCard({
    super.key,
    required this.history,
    this.onTap,
  });

  final List<AssetHistorySnapshot> history;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final positiveColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF176B5B);
    final negativeColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFD9534F);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE5E0D7);

    final monthlySeries = buildMonthlyAssetSeries(history);
    final slots = buildRecentSixMonthSlots(monthlySeries);
    final latest = monthlySeries.isNotEmpty ? monthlySeries.last : null;

    return Container(
      width: double.infinity,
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ??
              () => showMonthlyAssetHistorySheet(
                    context: context,
                    history: history,
                  ),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 헤더 ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.bar_chart_rounded,
                        size: 16,
                        color: isDark ? const Color(0xFF34D399) : primaryColor,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '월별 자산 기록·변화',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (latest != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              '기준일 ${formatSnapshotDateDisplay(latest.snapshot.date)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                                fontFeatures: _tabularFigures,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF272727)
                            : const Color(0xFFF4F1EA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '상세 비교',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFF34D399)
                                  : primaryColor,
                            ),
                          ),
                          const SizedBox(width: 1),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF34D399)
                                : primaryColor,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                if (latest == null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF252525)
                          : const Color(0xFFF8F6F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_toggle_off_rounded,
                          size: 24,
                          color: mutedText,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '아직 저장된 자산 기록이 없습니다.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.grey[200]
                                : const Color(0xFF3D3832),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '시세 갱신이 완료되면 오늘의 자산 기록이 자동으로 저장됩니다.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // ── 자산 증감 요약 배너 ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF252525)
                          : const Color(0xFFF8F6F1),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF303030)
                            : const Color(0xFFECE7DD),
                        width: 0.7,
                      ),
                    ),
                    child: latest.changeAmount == null
                        ? Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                                color: positiveColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '첫 월별 기록이 저장되었습니다. 다음 달 기록부터 자산 증감이 비교됩니다.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.grey[300]
                                        : const Color(0xFF5A5245),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      latest.isConsecutivePrevMonth
                                          ? '지난달 기록 대비 자산 증감'
                                          : '직전 기록(${latest.previousSnapshot!.dateTime.month}월) 대비 자산 증감',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? Colors.grey[200]
                                            : const Color(0xFF3B3630),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${formatSnapshotDateDisplay(latest.previousSnapshot!.date)} 기준 대비',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: mutedText,
                                        fontFeatures: _tabularFigures,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              _AssetDeltaPill(
                                changeAmount: latest.changeAmount!,
                                changeRate: latest.changeRate,
                                positiveColor: positiveColor,
                                negativeColor: negativeColor,
                                mutedColor: mutedText,
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),

                  // ── 최근 6개월 미니 막대 그래프 ──
                  _RecentSixMonthChart(
                    slots: slots,
                    isDark: isDark,
                    primaryColor:
                        isDark ? const Color(0xFF2E9E82) : primaryColor,
                    mutedText: mutedText,
                    borderColor: borderColor,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 12,
                        color: isDark
                            ? Colors.grey[500]
                            : const Color(0xFF9A9288),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '각 달 마지막 기록 기준 · 입출금 포함 자산 증감',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark
                                ? Colors.grey[500]
                                : const Color(0xFF9A9288),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssetDeltaPill extends StatelessWidget {
  const _AssetDeltaPill({
    required this.changeAmount,
    required this.changeRate,
    required this.positiveColor,
    required this.negativeColor,
    required this.mutedColor,
    this.onDarkHero = false,
  });

  final double changeAmount;
  final double? changeRate;
  final Color positiveColor;
  final Color negativeColor;
  final Color mutedColor;
  final bool onDarkHero;

  @override
  Widget build(BuildContext context) {
    final bool isPos = changeAmount > 0;
    final bool isNeg = changeAmount < 0;
    final Color fgColor = onDarkHero
        ? (isPos
            ? const Color(0xFF86EFAC)
            : (isNeg ? const Color(0xFFFCA5A5) : const Color(0xFFD6E8E4)))
        : (isPos ? positiveColor : (isNeg ? negativeColor : mutedColor));
    final Color bgColor = onDarkHero
        ? Colors.white.withValues(alpha: 0.14)
        : fgColor.withValues(alpha: 0.11);

    final String sign = isPos ? '+' : (isNeg ? '-' : '');
    final String amountText = '$sign${formatCurrency(changeAmount.abs())}';
    final String rateText = changeRate != null
        ? ' (${isPos ? '+' : ''}${changeRate!.toStringAsFixed(1)}%)'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPos || isNeg) ...[
            Icon(
              isPos
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 13,
              color: fgColor,
            ),
            const SizedBox(width: 2),
          ],
          Text(
            '$amountText$rateText',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: fgColor,
              fontFeatures: _tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

/// 최근 6개월 그래프 (기록 없는 달은 막대·0원 표시 없이 빈 슬롯으로 처리, 기준선 정렬)
class _RecentSixMonthChart extends StatelessWidget {
  const _RecentSixMonthChart({
    required this.slots,
    required this.isDark,
    required this.primaryColor,
    required this.mutedText,
    required this.borderColor,
  });

  final List<RecentMonthSlot> slots;
  final bool isDark;
  final Color primaryColor;
  final Color mutedText;
  final Color borderColor;

  String _compactAmount(double value) {
    final absVal = value.abs();
    if (absVal >= 100000000) {
      return '${(value / 100000000).toStringAsFixed(1)}억';
    }
    if (absVal >= 10000) {
      final man = value / 10000;
      return '${man.round()}만';
    }
    return '${value.round()}원';
  }

  @override
  Widget build(BuildContext context) {
    final recordedValues = slots
        .where((s) => s.point != null)
        .map((s) => s.point!.snapshot.totalValue)
        .toList();
    final double maxVal =
        recordedValues.isEmpty ? 1.0 : recordedValues.reduce(math.max);
    final double safeMax = maxVal <= 0 ? 1.0 : maxVal;

    int latestRecordedIdx = -1;
    for (int i = slots.length - 1; i >= 0; i--) {
      if (slots[i].point != null) {
        latestRecordedIdx = i;
        break;
      }
    }

    const double maxBarHeight = 62.0;

    return Column(
      children: [
        // ── 상단 막대 영역 (고정 높이 + 하단 기준선) ──
        SizedBox(
          height: 86,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(slots.length, (index) {
              final slot = slots[index];
              final point = slot.point;
              final isLatest = index == latestRecordedIdx;

              if (point == null) {
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '—',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.grey[700]
                                : const Color(0xFFCBC4B9),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final val = point.snapshot.totalValue;
              final ratio = val > 0 ? (val / safeMax).clamp(0.16, 1.0) : 0.08;
              final barHeight = maxBarHeight * ratio;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _compactAmount(val),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              isLatest ? FontWeight.w800 : FontWeight.w600,
                          color: isLatest ? primaryColor : mutedText,
                          fontFeatures: _tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: barHeight,
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 26),
                        decoration: BoxDecoration(
                          gradient: isLatest
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF13584B),
                                    Color(0xFF22947E),
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                )
                              : null,
                          color: isLatest
                              ? null
                              : primaryColor.withValues(
                                  alpha: isDark ? 0.38 : 0.28),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(7),
                            bottom: Radius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        // ── 기준선 ──
        Container(
          height: 1,
          color: borderColor.withValues(alpha: 0.9),
        ),
        const SizedBox(height: 6),
        // ── 하단 월 / 기준일 라벨 (6개 열 수평 라인 완벽 정렬) ──
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(slots.length, (index) {
            final slot = slots[index];
            final point = slot.point;
            final isLatest = index == latestRecordedIdx;

            return Expanded(
              child: Column(
                children: [
                  Text(
                    '${slot.month}월',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: point == null
                          ? FontWeight.w500
                          : (isLatest ? FontWeight.w800 : FontWeight.w600),
                      color: point == null
                          ? (isDark
                              ? Colors.grey[600]
                              : const Color(0xFFB3ABA0))
                          : (isLatest
                              ? (isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A))
                              : mutedText),
                      fontFeatures: _tabularFigures,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    point != null
                        ? formatSnapshotShortDate(point.snapshot.date)
                        : '',
                    style: TextStyle(
                      fontSize: 9.5,
                      color: isDark
                          ? Colors.grey[500]
                          : const Color(0xFF9A9288),
                      fontFeatures: _tabularFigures,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// 월별 기록 및 계좌별 비교 상세 바텀시트 열기
Future<void> showMonthlyAssetHistorySheet({
  required BuildContext context,
  required List<AssetHistorySnapshot> history,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (_) => MonthlyAssetHistorySheet(history: history),
  );
}

class MonthlyAssetHistorySheet extends StatefulWidget {
  const MonthlyAssetHistorySheet({
    super.key,
    required this.history,
  });

  final List<AssetHistorySnapshot> history;

  @override
  State<MonthlyAssetHistorySheet> createState() =>
      _MonthlyAssetHistorySheetState();
}

class _MonthlyAssetHistorySheetState extends State<MonthlyAssetHistorySheet> {
  late List<MonthlyAssetPoint> _monthlySeries;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _monthlySeries = buildMonthlyAssetSeries(widget.history);
    if (_monthlySeries.isNotEmpty) {
      _selectedIndex = _monthlySeries.length - 1;
    }
  }

  @override
  void didUpdateWidget(covariant MonthlyAssetHistorySheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.history != widget.history) {
      _monthlySeries = buildMonthlyAssetSeries(widget.history);
      if (_monthlySeries.isEmpty) {
        _selectedIndex = 0;
      } else if (_selectedIndex >= _monthlySeries.length) {
        _selectedIndex = _monthlySeries.length - 1;
      }
    }
  }

  static Color _accountColor(AccountType account) {
    switch (account) {
      case AccountType.general:
        return const Color(0xFF176B5B);
      case AccountType.isa:
        return const Color(0xFF2563EB);
      case AccountType.pension:
        return const Color(0xFF7C3AED);
      case AccountType.irp:
        return const Color(0xFFDB2777);
    }
  }

  static String _accountDisplayName(AccountType account) {
    switch (account) {
      case AccountType.general:
        return '일반계좌';
      case AccountType.isa:
        return 'ISA';
      case AccountType.pension:
        return '연금저축';
      case AccountType.irp:
        return 'IRP';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final positiveColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF176B5B);
    final negativeColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFD9534F);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    final surfaceBg = isDark ? const Color(0xFF161616) : const Color(0xFFFAF8F4);
    final cardBg = isDark ? const Color(0xFF212121) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF303030) : const Color(0xFFE7E2D8);

    final mediaQuery = MediaQuery.of(context);
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
    final maxSheetHeight = mediaQuery.size.height * 0.88;

    final selected =
        _monthlySeries.isNotEmpty ? _monthlySeries[_selectedIndex] : null;
    final sortedHoldings = selected == null
        ? const <AssetHoldingSnapshot>[]
        : (List<AssetHoldingSnapshot>.from(selected.snapshot.holdings)
          ..sort((a, b) => b.value.compareTo(a.value)));

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 상단 드래그 핸들 & 헤더 ──
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(
                bottom: BorderSide(color: borderColor, width: 0.7),
              ),
            ),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey[700]
                          : const Color(0xFFDDD8CE),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.bar_chart_rounded,
                        color: isDark ? const Color(0xFF34D399) : primaryColor,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '월별 자산 기록 · 계좌 비교',
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '월말 기준 스냅샷 및 전월 대비 자산 증감',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      iconSize: 20,
                      color: mutedText,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (selected == null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                  24, 32, 24, 36 + systemBottomPadding),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor),
                    ),
                    child: Icon(Icons.history_toggle_off_rounded,
                        size: 32, color: mutedText),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '저장된 월별 자산 기록이 없습니다.',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '보유 자산을 등록하고 시세 갱신이 정상 완료되면\n프로필별로 하루 1개씩 기록이 자동 보관됩니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: mutedText,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    20, 14, 20, 24 + systemBottomPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 월 선택 칩 목록 (최신순) ──
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _monthlySeries.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, revIdx) {
                          final realIdx = _monthlySeries.length - 1 - revIdx;
                          final item = _monthlySeries[realIdx];
                          final isSelected = realIdx == _selectedIndex;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedIndex = realIdx),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (isDark
                                        ? const Color(0xFF237A67)
                                        : const Color(0xFF156152))
                                    : cardBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.transparent
                                      : borderColor,
                                  width: 0.9,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF156152)
                                              .withValues(alpha: 0.25),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  '${item.year}.${item.month.toString().padLeft(2, '0')}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color:
                                        isSelected ? Colors.white : mutedText,
                                    fontFeatures: _tabularFigures,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 프리미엄 히어로 요약 카드 (딥 에메랄드 그라데이션) ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? const [Color(0xFF144239), Color(0xFF1C5F52)]
                              : const [Color(0xFF13584B), Color(0xFF1B7B69)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF13584B)
                                .withValues(alpha: isDark ? 0.35 : 0.22),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                '${selected.year}년 ${selected.month}월 총자산',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFD6EAE5),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 10.5,
                                      color: Color(0xFFE5F4F0),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '기준일 ${formatSnapshotDateDisplay(selected.snapshot.date)}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFE5F4F0),
                                        fontFeatures: _tabularFigures,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatCurrencyFull(selected.snapshot.totalValue),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.6,
                                fontFeatures: _tabularFigures,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          const SizedBox(height: 12),
                          if (selected.changeAmount != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        selected.isConsecutivePrevMonth
                                            ? '지난달 기록 대비 자산 증감'
                                            : '직전 기록 대비 자산 증감',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatSnapshotDateDisplay(selected.previousSnapshot!.date)} 기준 대비',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: Color(0xFFB8DCD4),
                                          fontFeatures: _tabularFigures,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _AssetDeltaPill(
                                  changeAmount: selected.changeAmount!,
                                  changeRate: selected.changeRate,
                                  positiveColor: positiveColor,
                                  negativeColor: negativeColor,
                                  mutedColor: mutedText,
                                  onDarkHero: true,
                                ),
                              ],
                            )
                          else
                            const Row(
                              children: [
                                Icon(
                                  Icons.flag_outlined,
                                  size: 14,
                                  color: Color(0xFFB8DCD4),
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '첫 월별 기록입니다 (비교할 이전 기록 없음)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFD6EAE5),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── 계좌별 비교 섹션 ──
                    _SectionHeader(
                      icon: Icons.account_balance_outlined,
                      title: selected.previousSnapshot != null
                          ? '계좌별 자산 증감 비교'
                          : '계좌별 자산 현황',
                      trailing: selected.previousSnapshot != null
                          ? '비중 · 전월 대비'
                          : '계좌 비중',
                      isDark: isDark,
                      primaryColor: primaryColor,
                      mutedText: mutedText,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0;
                              i < AccountType.values.length;
                              i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                thickness: 0.6,
                                color: borderColor,
                              ),
                            _buildAccountRow(
                              account: AccountType.values[i],
                              selected: selected,
                              isDark: isDark,
                              positiveColor: positiveColor,
                              negativeColor: negativeColor,
                              mutedText: mutedText,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── 기준일 기록 종목 스냅샷 ──
                    if (sortedHoldings.isNotEmpty) ...[
                      _SectionHeader(
                        icon: Icons.pie_chart_outline_rounded,
                        title: '기준일 보유 종목 스냅샷',
                        trailing: '${sortedHoldings.length}개 종목',
                        isDark: isDark,
                        primaryColor: primaryColor,
                        mutedText: mutedText,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 0.8),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0;
                                i < sortedHoldings.length;
                                i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  thickness: 0.6,
                                  color: borderColor,
                                ),
                              _buildHoldingSnapshotRow(
                                item: sortedHoldings[i],
                                totalValue: selected.snapshot.totalValue,
                                isDark: isDark,
                                mutedText: mutedText,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // ── 전체 월별 기록 히스토리 ──
                    _SectionHeader(
                      icon: Icons.history_rounded,
                      title: '전체 월별 기록',
                      trailing: '총 ${_monthlySeries.length}개월',
                      isDark: isDark,
                      primaryColor: primaryColor,
                      mutedText: mutedText,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Column(
                        children: [
                          for (int revIdx = 0;
                              revIdx < _monthlySeries.length;
                              revIdx++) ...[
                            if (revIdx > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                thickness: 0.6,
                                color: borderColor,
                              ),
                            Builder(
                              builder: (context) {
                                final realIdx =
                                    _monthlySeries.length - 1 - revIdx;
                                final pt = _monthlySeries[realIdx];
                                final isCurrentSel = realIdx == _selectedIndex;
                                return Material(
                                  color: isCurrentSel
                                      ? primaryColor.withValues(
                                          alpha: isDark ? 0.14 : 0.06)
                                      : Colors.transparent,
                                  child: InkWell(
                                    onTap: () => setState(
                                        () => _selectedIndex = realIdx),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 13),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 160),
                                            width: 3.5,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              color: isCurrentSel
                                                  ? (isDark
                                                      ? const Color(0xFF34D399)
                                                      : primaryColor)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${pt.year}년 ${pt.month}월',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color: isDark
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF1A1A1A),
                                                    fontFeatures:
                                                        _tabularFigures,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '기준일 ${formatSnapshotDateDisplay(pt.snapshot.date)}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: mutedText,
                                                    fontFeatures:
                                                        _tabularFigures,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                formatCurrencyFull(
                                                    pt.snapshot.totalValue),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF1A1A1A),
                                                  fontFeatures: _tabularFigures,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              if (pt.changeAmount != null)
                                                Text(
                                                  '${pt.changeAmount! > 0 ? '+' : (pt.changeAmount! < 0 ? '-' : '')}${formatCurrency(pt.changeAmount!.abs())}'
                                                  '${pt.changeRate != null ? ' (${pt.changeAmount! > 0 ? '+' : ''}${pt.changeRate!.toStringAsFixed(1)}%)' : ''}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: pt.changeAmount! > 0
                                                        ? positiveColor
                                                        : (pt.changeAmount! < 0
                                                            ? negativeColor
                                                            : mutedText),
                                                    fontFeatures:
                                                        _tabularFigures,
                                                  ),
                                                )
                                              else
                                                Text(
                                                  '첫 기록',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: mutedText,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 하단 안내 박스 ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E1E)
                            : const Color(0xFFF2EEE6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1.5),
                            child: Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '입출금 내역은 별도 구분하지 않으므로 모든 증감은 총자산 기준 ‘자산 증감’으로 표시됩니다.\n'
                              '과거 기록은 기준일 시점의 스냅샷으로 보존되며 현재 자산을 수정·삭제해도 변경되지 않습니다.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAccountRow({
    required AccountType account,
    required MonthlyAssetPoint selected,
    required bool isDark,
    required Color positiveColor,
    required Color negativeColor,
    required Color mutedText,
  }) {
    final currentVal = selected.snapshot.accountTotals[account] ?? 0.0;
    final total = selected.snapshot.totalValue;
    final share = total > 0 ? (currentVal / total) * 100.0 : 0.0;
    final diff = selected.accountChangeAmount(account);
    final accColor = _accountColor(account);

    final diffColor = diff == null
        ? mutedText
        : (diff > 0 ? positiveColor : (diff < 0 ? negativeColor : mutedText));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accColor.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: accColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _accountDisplayName(account),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${share.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: mutedText,
                        fontFeatures: _tabularFigures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (share / 100.0).clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: isDark
                        ? const Color(0xFF2E2E2E)
                        : const Color(0xFFEEEAE1),
                    valueColor: AlwaysStoppedAnimation<Color>(accColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrencyFull(currentVal),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: currentVal > 0
                      ? (isDark ? Colors.white : const Color(0xFF1A1A1A))
                      : mutedText,
                  fontFeatures: _tabularFigures,
                ),
              ),
              const SizedBox(height: 2),
              if (diff != null)
                Text(
                  diff == 0
                      ? '변동 없음'
                      : '${diff > 0 ? '+' : '-'}${formatCurrency(diff.abs())}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: diffColor,
                    fontFeatures: _tabularFigures,
                  ),
                )
              else
                Text(
                  '비중 ${share.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 11,
                    color: mutedText,
                    fontFeatures: _tabularFigures,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHoldingSnapshotRow({
    required AssetHoldingSnapshot item,
    required double totalValue,
    required bool isDark,
    required Color mutedText,
  }) {
    final weight = totalValue > 0 ? (item.value / totalValue) * 100.0 : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color:
                              isDark ? Colors.white : const Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _accountColor(item.account)
                            .withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        item.account.label,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: _accountColor(item.account),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.type == AssetType.cash
                      ? '현금 자산 (${item.currency})'
                      : '${formatQuantity(item.quantity)}주 · ${item.currency} ${formatNumber(item.originalPrice ?? item.price)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: mutedText,
                    fontFeatures: _tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrencyFull(item.value),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  fontFeatures: _tabularFigures,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${weight.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: mutedText,
                  fontFeatures: _tabularFigures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.isDark,
    required this.primaryColor,
    required this.mutedText,
  });

  final IconData icon;
  final String title;
  final String trailing;
  final bool isDark;
  final Color primaryColor;
  final Color mutedText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? const Color(0xFF34D399) : primaryColor,
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            letterSpacing: -0.2,
          ),
        ),
        const Spacer(),
        Text(
          trailing,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: mutedText,
          ),
        ),
      ],
    );
  }
}
