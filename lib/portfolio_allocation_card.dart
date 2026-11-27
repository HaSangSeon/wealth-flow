import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';
import 'formatters.dart';
import 'common_widgets.dart';

const _allocTabularFigures = [FontFeature.tabularFigures()];

class _AllocationItem {
  final String label;
  final double value;
  final double percent;
  final int count;
  final Color color;

  _AllocationItem({
    required this.label,
    required this.value,
    required this.percent,
    required this.count,
    required this.color,
  });
}

class PortfolioAllocationCard extends StatefulWidget {
  const PortfolioAllocationCard({
    super.key,
    required this.holdings,
    required this.lastExchangeRate,
  });

  final List<Holding> holdings;
  final double lastExchangeRate;

  @override
  State<PortfolioAllocationCard> createState() =>
      _PortfolioAllocationCardState();
}

class _PortfolioAllocationCardState extends State<PortfolioAllocationCard> {
  bool _showByAssetClass = true;
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final isEmpty = widget.holdings.isEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final accentEmerald =
        isDark ? const Color(0xFF237A67) : const Color(0xFF156152);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final subPanelBg =
        isDark ? const Color(0xFF252525) : const Color(0xFFF8F6F1);
    final borderColor =
        isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE5E0D7);

    // 1. 데이터 집계 (금액 + 종목 수)
    final assetValues = <AssetType, double>{};
    final assetCounts = <AssetType, int>{};
    final accountValues = <AccountType, double>{};
    final accountCounts = <AccountType, int>{};

    for (final holding in widget.holdings) {
      final val = holding.quantity * holding.price;
      assetValues[holding.type] = (assetValues[holding.type] ?? 0) + val;
      assetCounts[holding.type] = (assetCounts[holding.type] ?? 0) + 1;
      accountValues[holding.account] =
          (accountValues[holding.account] ?? 0) + val;
      accountCounts[holding.account] =
          (accountCounts[holding.account] ?? 0) + 1;
    }

    final categories = <String>[];
    final values = <double>[];
    final counts = <int>[];
    final colors = <Color>[];

    if (_showByAssetClass) {
      const types = [
        AssetType.koreanStock,
        AssetType.usStock,
        AssetType.etf,
      ];
      const labels = ['국내주식', '해외주식', 'ETF'];
      const palette = [
        Color(0xFF176B5B), // 국내주식 (에메랄드)
        Color(0xFF2563EB), // 해외주식 (로열블루)
        Color(0xFFD99416), // ETF (딥 앰버골드)
      ];

      for (int i = 0; i < types.length; i++) {
        categories.add(labels[i]);
        values.add(assetValues[types[i]] ?? 0);
        counts.add(assetCounts[types[i]] ?? 0);
        colors.add(palette[i]);
      }
    } else {
      const accounts = [
        AccountType.general,
        AccountType.isa,
        AccountType.pension,
        AccountType.irp,
      ];
      const labels = ['일반계좌', 'ISA', '연금저축', 'IRP'];
      const palette = [
        Color(0xFF176B5B), // 일반계좌
        Color(0xFF2563EB), // ISA
        Color(0xFF7C3AED), // 연금저축
        Color(0xFFDB2777), // IRP
      ];

      for (int i = 0; i < accounts.length; i++) {
        categories.add(labels[i]);
        values.add(accountValues[accounts[i]] ?? 0);
        counts.add(accountCounts[accounts[i]] ?? 0);
        colors.add(palette[i]);
      }
    }

    final total = values.fold<double>(0, (sum, val) => sum + val);
    final displayData = <_AllocationItem>[];

    if (isEmpty || total <= 0) {
      for (int i = 0; i < categories.length; i++) {
        displayData.add(
          _AllocationItem(
            label: categories[i],
            value: 0.0,
            percent: 0.0,
            count: counts[i],
            color: colors[i],
          ),
        );
      }
    } else {
      for (int i = 0; i < categories.length; i++) {
        if (values[i] > 0) {
          final percent = (values[i] / total) * 100;
          displayData.add(
            _AllocationItem(
              label: categories[i],
              value: values[i],
              percent: percent,
              count: counts[i],
              color: colors[i],
            ),
          );
        }
      }
      displayData.sort((a, b) => b.value.compareTo(a.value));
    }

    final safeSelectedIdx =
        (_selectedIndex != null && _selectedIndex! < displayData.length)
            ? _selectedIndex!
            : 0;
    final focusedItem =
        displayData.isNotEmpty ? displayData[safeSelectedIdx] : null;

    // 보조 인사이트 지표 계산
    final double usAndEtfValue =
        (assetValues[AssetType.usStock] ?? 0.0) + (assetValues[AssetType.etf] ?? 0.0);
    final double koreanValue = assetValues[AssetType.koreanStock] ?? 0.0;
    final double koreanRatio = total > 0 ? (koreanValue / total) * 100.0 : 0.0;
    final double taxAdvValue = (accountValues[AccountType.isa] ?? 0.0) +
        (accountValues[AccountType.pension] ?? 0.0) +
        (accountValues[AccountType.irp] ?? 0.0);
    final double taxAdvRatio = total > 0 ? (taxAdvValue / total) * 100.0 : 0.0;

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
          // ── 1. 헤더 (타이틀 + 세그먼트 토글) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      Icons.pie_chart_rounded,
                      size: 16,
                      color: isDark ? const Color(0xFF34D399) : primaryColor,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '자산 비중 분석',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 2),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              showModernHelpDialog(
                                context: context,
                                title: '자산 비중 분석 안내',
                                badge: '포트폴리오 가이드',
                                icon: Icons.pie_chart_outline_rounded,
                                content:
                                    '• 자산군별 비중: 국내주식, 해외주식, ETF의 보유 비율을 분석하여 특정 자산군 쏠림 위험을 분산합니다.\n'
                                    '• 계좌별 비중: 일반 위탁 계좌와 절세 계좌(연금저축/IRP/ISA)의 자산 배분 비중을 한눈에 점검할 수 있습니다.\n'
                                    '• 균형 있는 투자: 항목을 터치하면 해당 비중을 차트 중앙에서 자세히 확인할 수 있습니다.',
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.help_outline_rounded,
                                size: 14.5,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isEmpty
                            ? '보유 자산 구성 요약'
                            : '총 ${widget.holdings.length}개 종목 · ${displayData.length}개 항목 분산',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                          fontFeatures: _allocTabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                height: 32,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF282828)
                      : const Color(0xFFF2EFE9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF363636)
                        : const Color(0xFFE5E0D7),
                    width: 0.7,
                  ),
                ),
                child: Row(
                  children: [
                    _buildToggleButton(
                      label: '자산군별',
                      isSelected: _showByAssetClass,
                      accentColor: accentEmerald,
                      onTap: () => setState(() {
                        _showByAssetClass = true;
                        _selectedIndex = null;
                      }),
                    ),
                    const SizedBox(width: 2),
                    _buildToggleButton(
                      label: '계좌별',
                      isSelected: !_showByAssetClass,
                      accentColor: accentEmerald,
                      onTap: () => setState(() {
                        _showByAssetClass = false;
                        _selectedIndex = null;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── 2. 상단: 도넛 차트 + 핵심 인사이트 타일 2종 ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 도넛 링 차트
              SizedBox(
                width: 118,
                height: 118,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(112, 112),
                      painter: DonutChartPainter(
                        values: displayData.map((d) => d.value).toList(),
                        colors: displayData.map((d) => d.color).toList(),
                        selectedIndex:
                            isEmpty || total <= 0 ? null : safeSelectedIdx,
                        trackColor: isDark
                            ? const Color(0xFF2C2C2C)
                            : const Color(0xFFEEEAE1),
                        strokeWidth: 13,
                      ),
                    ),
                    if (isEmpty || total <= 0)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pie_chart_outline_rounded,
                            size: 22,
                            color: mutedText,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '0%',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: mutedText,
                              fontFeatures: _allocTabularFigures,
                            ),
                          ),
                        ],
                      )
                    else if (focusedItem != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              focusedItem.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: mutedText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${focusedItem.percent.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w900,
                                color: focusedItem.color,
                                letterSpacing: -0.5,
                                fontFeatures: _allocTabularFigures,
                              ),
                            ),
                            Text(
                              '${focusedItem.count}종목',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: mutedText,
                                fontFeatures: _allocTabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // 우측 핵심 요약 타일 2개 (빈 공간 없이 밀도 있는 정보 제공)
              Expanded(
                child: Column(
                  children: [
                    // 타일 1: 최대 비중 항목
                    _buildInsightTile(
                      isDark: isDark,
                      bgColor: subPanelBg,
                      borderColor: borderColor,
                      accentColor: (!isEmpty && focusedItem != null)
                          ? focusedItem.color
                          : primaryColor,
                      label: _selectedIndex != null ? '선택 항목 비중' : '가장 큰 비중',
                      title: (!isEmpty && focusedItem != null)
                          ? '${focusedItem.label} ${focusedItem.percent.toStringAsFixed(1)}%'
                          : '미등록',
                      subtitle: (!isEmpty && focusedItem != null)
                          ? formatCurrencyFull(focusedItem.value)
                          : '자산을 등록해 보세요',
                      mutedText: mutedText,
                    ),
                    const SizedBox(height: 8),
                    // 타일 2: 해외·ETF vs 국내 비율 또는 절세계좌 비율
                    _buildInsightTile(
                      isDark: isDark,
                      bgColor: subPanelBg,
                      borderColor: borderColor,
                      accentColor: _showByAssetClass
                          ? const Color(0xFF176B5B)
                          : const Color(0xFF7C3AED),
                      label: _showByAssetClass ? '해외·ETF · 국내 비율' : '절세 계좌 비중',
                      title: isEmpty || total <= 0
                          ? '0.0%'
                          : (_showByAssetClass
                              ? '해외·ETF ${(100 - koreanRatio).clamp(0.0, 100.0).toStringAsFixed(1)}%'
                              : '절세 ${taxAdvRatio.toStringAsFixed(1)}%'),
                      subtitle: isEmpty || total <= 0
                          ? (_showByAssetClass
                              ? '해외주식·ETF vs 국내주식'
                              : 'ISA · 연금저축 · IRP 합계')
                          : (_showByAssetClass
                              ? '국내 ${koreanRatio.toStringAsFixed(1)}% · 해외·ETF ${formatCurrency(usAndEtfValue)}'
                              : 'ISA·연금·IRP ${formatCurrency(taxAdvValue)}'),
                      mutedText: mutedText,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── 3. 하단: 항목별 상세 비중 리스트 (프로그레스 바 + 금액 + 비율 정렬) ──
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: subPanelBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF303030)
                    : const Color(0xFFECE7DD),
                width: 0.7,
              ),
            ),
            child: Column(
              children: List.generate(displayData.length, (index) {
                final item = displayData[index];
                final isSelected =
                    !isEmpty && total > 0 && index == safeSelectedIdx;
                return Column(
                  children: [
                    if (index > 0)
                      Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 14,
                        thickness: 0.6,
                        color: borderColor,
                      ),
                    Material(
                      color: isSelected
                          ? item.color.withValues(alpha: isDark ? 0.12 : 0.06)
                          : Colors.transparent,
                      borderRadius: BorderRadius.vertical(
                        top: index == 0
                            ? const Radius.circular(14)
                            : Radius.zero,
                        bottom: index == displayData.length - 1
                            ? const Radius.circular(14)
                            : Radius.zero,
                      ),
                      child: InkWell(
                        onTap: (isEmpty || total <= 0)
                            ? null
                            : () => setState(() => _selectedIndex = index),
                        borderRadius: BorderRadius.vertical(
                          top: index == 0
                              ? const Radius.circular(14)
                              : Radius.zero,
                          bottom: index == displayData.length - 1
                              ? const Radius.circular(14)
                              : Radius.zero,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: item.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  if (!isEmpty && item.count > 0) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '${item.count}종목',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: mutedText,
                                        fontFeatures: _allocTabularFigures,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Text(
                                    formatCurrencyFull(item.value),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.grey[200]
                                          : const Color(0xFF332E28),
                                      fontFeatures: _allocTabularFigures,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    constraints:
                                        const BoxConstraints(minWidth: 46),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: item.color.withValues(
                                          alpha: isEmpty ? 0.08 : 0.13),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${item.percent.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color:
                                            isEmpty ? mutedText : item.color,
                                        fontFeatures: _allocTabularFigures,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: (item.percent / 100.0).clamp(0.0, 1.0),
                                  minHeight: 4.5,
                                  backgroundColor: isDark
                                      ? const Color(0xFF333333)
                                      : const Color(0xFFE9E4DA),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isEmpty
                                        ? item.color.withValues(alpha: 0.25)
                                        : item.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),

          if (isEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: mutedText,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '자산을 등록하시면 자산군 및 계좌별 투자 비중이 자동 분석됩니다.',
                    style: TextStyle(
                      fontSize: 11,
                      color: mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightTile({
    required bool isDark,
    required Color bgColor,
    required Color borderColor,
    required Color accentColor,
    required String label,
    required String title,
    required String subtitle,
    required Color mutedText,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF303030) : const Color(0xFFECE7DD),
          width: 0.7,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 32,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: mutedText,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    fontFeatures: _allocTabularFigures,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                    fontFeatures: _allocTabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required String label,
    required bool isSelected,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.grey[400] : const Color(0xFF7A7265)),
          ),
        ),
      ),
    );
  }
}

class DonutChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final int? selectedIndex;
  final Color trackColor;
  final double strokeWidth;

  DonutChartPainter({
    required this.values,
    required this.colors,
    this.selectedIndex,
    required this.trackColor,
    this.strokeWidth = 13.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // 기본 배경 트랙 링
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final total = values.fold<double>(0, (sum, val) => sum + val);
    if (total <= 0) return;

    final activeCount = values.where((v) => v > 0).length;
    double startAngle = -math.pi / 2;

    for (int i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweepAngle = (values[i] / total) * 2 * math.pi;
      final isSelected = selectedIndex == i;

      final paint = Paint()
        ..color = (selectedIndex == null || isSelected)
            ? colors[i % colors.length]
            : colors[i % colors.length].withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeCap = activeCount == 1 ? StrokeCap.butt : StrokeCap.round
        ..strokeWidth = isSelected ? strokeWidth + 1.5 : strokeWidth;

      if (activeCount == 1) {
        canvas.drawCircle(center, radius, paint);
      } else {
        final gap = math.min(0.06, sweepAngle * 0.35);
        final drawSweep = math.max(0.02, sweepAngle - gap);
        canvas.drawArc(rect, startAngle + gap / 2, drawSweep, false, paint);
      }
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant DonutChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.trackColor != trackColor;
  }
}
