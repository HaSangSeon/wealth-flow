import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const _newsTabularFigures = [FontFeature.tabularFigures()];

/// 종목 뉴스 브리핑 전체보기 바텀시트
class PortfolioNewsSheet extends StatefulWidget {
  const PortfolioNewsSheet({
    super.key,
    required this.newsItems,
    this.onRefresh,
  });

  final List<Map<String, dynamic>> newsItems;
  final Future<void> Function()? onRefresh;

  static Future<void> show(
    BuildContext context, {
    required List<Map<String, dynamic>> newsItems,
    Future<void> Function()? onRefresh,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) => PortfolioNewsSheet(
        newsItems: newsItems,
        onRefresh: onRefresh,
      ),
    );
  }

  @override
  State<PortfolioNewsSheet> createState() => _PortfolioNewsSheetState();
}

class _PortfolioNewsSheetState extends State<PortfolioNewsSheet> {
  String _selectedHolding = '전체';
  bool _isRefreshing = false;

  List<String> get _holdingFilterList {
    final Set<String> holdings = {'전체'};
    for (final item in widget.newsItems) {
      final name = item['holdingName']?.toString();
      if (name != null && name.isNotEmpty) {
        holdings.add(name);
      }
    }
    return holdings.toList();
  }

  List<Map<String, dynamic>> get _filteredNews {
    if (_selectedHolding == '전체') {
      return widget.newsItems;
    }
    return widget.newsItems
        .where((item) => item['holdingName'] == _selectedHolding)
        .toList();
  }

  int _countForHolding(String holding) {
    if (holding == '전체') return widget.newsItems.length;
    return widget.newsItems
        .where((item) => item['holdingName'] == holding)
        .length;
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    DateTime dt;
    if (timestamp is int) {
      dt = DateTime.fromMillisecondsSinceEpoch(
        timestamp < 10000000000 ? timestamp * 1000 : timestamp,
      );
    } else {
      return '';
    }

    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return '방금 전';
    if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
    if (diff.inHours < 24) return '${diff.inHours}시간 전';
    if (diff.inDays < 7) return '${diff.inDays}일 전';
    return '${dt.month}.${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final accentEmerald =
        isDark ? const Color(0xFF237A67) : const Color(0xFF156152);
    final surfaceBg =
        isDark ? const Color(0xFF161616) : const Color(0xFFFAF8F4);
    final cardBg = isDark ? const Color(0xFF212121) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF303030) : const Color(0xFFE7E2D8);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final filterList = _holdingFilterList;
    final displayNews = _filteredNews;
    final mediaQuery = MediaQuery.of(context);
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);

    return Container(
      height: mediaQuery.size.height * 0.88,
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── 상단 고정 헤더 + 종목 필터 바 ──
          Container(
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
                // 드래그 핸들
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 12),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey[700]
                          : const Color(0xFFDDD8CE),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // 타이틀 + 새로고침 + 닫기
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 14, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.newspaper_rounded,
                          size: 19,
                          color:
                              isDark ? const Color(0xFF34D399) : primaryColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '종목 뉴스 브리핑',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1A1A1A),
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '보유 종목 실시간 뉴스 · 총 ${widget.newsItems.length}건',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                                fontFeatures: _newsTabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onRefresh != null)
                        IconButton(
                          icon: _isRefreshing
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: isDark
                                        ? const Color(0xFF34D399)
                                        : primaryColor,
                                  ),
                                )
                              : Icon(Icons.refresh_rounded,
                                  size: 20, color: mutedText),
                          tooltip: '뉴스 새로고침',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 34, minHeight: 34),
                          onPressed: _isRefreshing
                              ? null
                              : () async {
                                  setState(() => _isRefreshing = true);
                                  try {
                                    await widget.onRefresh!();
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isRefreshing = false);
                                    }
                                  }
                                },
                        ),
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: mutedText),
                        tooltip: '닫기',
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 34, minHeight: 34),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                // 종목 필터 가로 스크롤 필 바
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filterList.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final holding = filterList[index];
                      final isSelected = holding == _selectedHolding;
                      final count = _countForHolding(holding);

                      return GestureDetector(
                        onTap: () => setState(() => _selectedHolding = holding),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accentEmerald
                                : (isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFF5F2EB)),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : borderColor,
                              width: 0.8,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color:
                                          accentEmerald.withValues(alpha: 0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                holding,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isSelected ? Colors.white : mutedText,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5.5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.2)
                                      : (isDark
                                          ? const Color(0xFF383838)
                                          : const Color(0xFFE8E3D9)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        isSelected ? Colors.white : mutedText,
                                    fontFeatures: _newsTabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

          // ── 세로 기사 카드 피드 리스트 ──
          Expanded(
            child: displayNews.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: borderColor),
                          ),
                          child: Icon(
                            Icons.feed_outlined,
                            size: 30,
                            color: mutedText,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '해당 종목의 최신 기사가 없습니다.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.grey[300]
                                : const Color(0xFF3B3630),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      14,
                      18,
                      24 + systemBottomPadding,
                    ),
                    itemCount: displayNews.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final news = displayNews[index];
                      final hasImage = news['imageUrl'] != null &&
                          news['imageUrl'].toString().isNotEmpty;
                      final hasSummary = news['summary'] != null &&
                          news['summary'].toString().isNotEmpty;
                      final holdingName =
                          news['holdingName']?.toString() ?? '';
                      final symbol = news['symbol']?.toString() ?? '';
                      final publisher = news['publisher']?.toString() ?? '';
                      final timeText =
                          _formatTime(news['providerPublishTime']);

                      return Container(
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 0.8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.2 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () async {
                              final rawLink = news['link']?.toString() ?? '';
                              if (rawLink.isEmpty) return;
                              final url = Uri.parse(rawLink);
                              try {
                                if (await canLaunchUrl(url)) {
                                  await launchUrl(
                                    url,
                                    mode: LaunchMode.inAppBrowserView,
                                  );
                                }
                              } catch (e) {
                                debugPrint('Error launching news url: $e');
                              }
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 1. 상단 메타 (종목 배지 + 심볼 | 발행 시간)
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2.5),
                                          decoration: BoxDecoration(
                                            color: primaryColor.withValues(
                                                alpha: isDark ? 0.2 : 0.1),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            symbol.isNotEmpty
                                                ? '$holdingName · $symbol'
                                                : holdingName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: isDark
                                                  ? const Color(0xFF34D399)
                                                  : primaryColor,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (timeText.isNotEmpty)
                                        Text(
                                          timeText,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: mutedText,
                                            fontFeatures: _newsTabularFigures,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // 2. 중단 (기사 헤드라인 + 요약 + 썸네일)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              news['title']?.toString() ?? '',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.38,
                                                color: isDark
                                                    ? Colors.white
                                                    : const Color(0xFF1A1A1A),
                                                letterSpacing: -0.25,
                                              ),
                                            ),
                                            if (hasSummary) ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                news['summary'].toString(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w400,
                                                  color: mutedText,
                                                  height: 1.42,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (hasImage) ...[
                                        const SizedBox(width: 12),
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(11),
                                            border: Border.all(
                                              color: borderColor,
                                              width: 0.6,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10.5),
                                            child: Image.network(
                                              news['imageUrl'].toString(),
                                              width: 68,
                                              height: 68,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // 3. 하단 (언론사 + 기사 원문 보기)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          publisher,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isDark
                                                ? Colors.grey[500]
                                                : const Color(0xFF948C80),
                                          ),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '원문 보기',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? const Color(0xFF34D399)
                                                  : primaryColor,
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          Icon(
                                            Icons.open_in_new_rounded,
                                            size: 11.5,
                                            color: isDark
                                                ? const Color(0xFF34D399)
                                                : primaryColor,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
