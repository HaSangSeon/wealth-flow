import 'package:flutter/material.dart';
import 'models.dart';
import 'asset_history.dart';
import 'asset_history_widgets.dart';
import 'formatters.dart';
import 'premium.dart';
import 'stock_chart_sheet.dart';
import 'portfolio_allocation_card.dart';
import 'portfolio_news_carousel.dart';
import 'profile_sheet.dart';
import 'holding_form_sheet.dart';
import 'stock_alert_service.dart';
import 'common_widgets.dart';

class AssetManagementTab extends StatelessWidget {
  const AssetManagementTab({
    super.key,
    required this.storage,
    required this.holdings,
    this.assetHistory = const [],
    required this.currentValue,
    this.lastSyncedAt,
    required this.lastExchangeRate,
    required this.isSyncing,
    required this.showForeignInKrw,
    required this.onToggleForeignInKrw,
    required this.onAdd,
    required this.onEdit,
    required this.onAdjustQuantity,
    required this.onDelete,
    required this.onRefresh,
    required this.onPremiumChanged,
    required this.onProfileTap,
    this.onTrySample,
    this.onDataRestored,
  });

  final StorageService storage;
  final List<Holding> holdings;
  final List<AssetHistorySnapshot> assetHistory;
  final double currentValue;
  final DateTime? lastSyncedAt;
  final double lastExchangeRate;
  final bool isSyncing;
  final bool showForeignInKrw;
  final ValueChanged< bool> onToggleForeignInKrw;
  final VoidCallback onAdd;
  final ValueChanged<Holding> onEdit;
  final void Function(Holding holding, double delta) onAdjustQuantity;
  final ValueChanged<Holding> onDelete;
  final Future<void> Function() onRefresh;
  final VoidCallback onPremiumChanged;
  final VoidCallback onProfileTap;
  final VoidCallback? onTrySample;
  final VoidCallback? onDataRestored;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          key: refreshIndicatorKey,
          onRefresh: onRefresh,
          color: const Color(0xFF176B5B),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. 헤더 (프로필 + 액션 버튼)
                      Row(
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: onProfileTap,
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      Builder(
                                        builder: (context) {
                                          if (storage.isAllProfilesMode) {
                                            return Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: isDark
                                                      ? const [
                                                          Color(0xFF134E42),
                                                          Color(0xFF1F7A68),
                                                        ]
                                                      : const [
                                                          Color(0xFF104D42),
                                                          Color(0xFF1D7A68),
                                                        ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(13),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(0xFF176B5B)
                                                        .withValues(
                                                            alpha: isDark
                                                                ? 0.35
                                                                : 0.22),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: const Icon(
                                                Icons.groups_rounded,
                                                color: Colors.white,
                                                size: 23,
                                              ),
                                            );
                                          }
                                          final profiles = storage.profiles;
                                          final activeIndex =
                                              ProfileVisualStyle.indexForProfile(
                                            profiles,
                                            storage.activeProfileId,
                                          );
                                          final activeProfile =
                                              profiles[activeIndex];
                                          final avatarAbsPath =
                                              storage.getAvatarAbsolutePath(
                                                  activeProfile.avatarPath);
                                          return ProfileAvatarBadge(
                                            name: activeProfile.name,
                                            colorIndex: activeIndex,
                                            avatarAbsPath: avatarAbsPath,
                                            size: 44,
                                            isCircle: false,
                                            borderRadius: 13,
                                            fontSize: 18,
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    storage.isAllProfilesMode
                                                        ? '전체 합산'
                                                        : storage.profiles
                                                            .firstWhere(
                                                              (p) =>
                                                                  p.id ==
                                                                  storage
                                                                      .activeProfileId,
                                                              orElse: () => storage
                                                                  .profiles
                                                                  .first,
                                                            )
                                                            .name,
                                                    style: const TextStyle(
                                                      fontSize: 19.5,
                                                      fontWeight: FontWeight.w800,
                                                      letterSpacing: -0.4,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (storage
                                                    .isAllProfilesMode) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                            horizontal: 6.5,
                                                            vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? const Color(
                                                              0xFF1A3A32)
                                                          : const Color(
                                                              0xFFE8F5F1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20),
                                                      border: Border.all(
                                                        color: isDark
                                                            ? const Color(
                                                                    0xFF34D399)
                                                                .withValues(
                                                                    alpha: 0.3)
                                                            : const Color(
                                                                    0xFF176B5B)
                                                                .withValues(
                                                                    alpha: 0.2),
                                                        width: 0.7,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '${storage.profiles.length}개 통합',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: isDark
                                                            ? const Color(
                                                                0xFF34D399)
                                                            : const Color(
                                                                0xFF176B5B),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(width: 5),
                                                Container(
                                                  width: 20,
                                                  height: 20,
                                                  decoration: BoxDecoration(
                                                    color: isDark
                                                        ? const Color(0xFF282828)
                                                        : const Color(0xFFECE7DD),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons
                                                        .keyboard_arrow_down_rounded,
                                                    size: 16,
                                                    color: isDark
                                                        ? Colors.grey[300]
                                                        : const Color(0xFF5E574E),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              storage.isAllProfilesMode
                                                  ? '모든 프로필 통합 자산 및 배당 관리'
                                                  : '내 자산 입력 및 관리',
                                              style: TextStyle(
                                                color: isDark
                                                    ? Colors.grey[400]
                                                    : const Color(0xFF7A7265),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          HeaderActionButtons(
                            storage: storage,
                            onNotificationChanged: () {},
                            onDataRestored: onDataRestored,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 2. 총 자산 요약 히어로 카드
                      _TotalWealthHeroCard(
                        holdings: holdings,
                        currentValue: currentValue,
                        lastSyncedAt: lastSyncedAt,
                        lastExchangeRate: lastExchangeRate,
                        isSyncing: isSyncing,
                        isAllProfilesMode: storage.isAllProfilesMode,
                        onRefresh: onRefresh,
                        onAdd: onAdd,
                      ),
                      const SizedBox(height: 16),

                      // 2-1. 월별 자산 기록·변화 카드
                      MonthlyAssetHistoryCard(history: assetHistory),
                      const SizedBox(height: 16),

                      // 3. 보유 자산 목록 통합 카드 (헤더 + N개 뱃지 + 원화환산 + 자산추가 버튼 + 내부 종목 타일 리스트)
// ── 자산 목록 통합 카드 ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE5E0D7),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 카드 내부 헤더
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      Icons.format_list_bulleted_rounded,
                                      size: 15,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    '자산 목록',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE8E4DC),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${holdings.length}개',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.grey[300] : const Color(0xFF5E574E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '원화 환산',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark ? Colors.grey[400] : const Color(0xFF6E675E),
                                    ),
                                  ),
                                  const SizedBox(width: 1),
                                  SizedBox(
                                    height: 24,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Switch(
                                        value: showForeignInKrw,
                                        onChanged: onToggleForeignInKrw,
                                        activeThumbColor: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: onAdd,
                                    borderRadius: BorderRadius.circular(7),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 4.5),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primary,
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.add, size: 12, color: Colors.white),
                                          SizedBox(width: 2),
                                          Text(
                                            '자산 추가',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // 카드 내부 콘텐츠 (종목 목록 또는 빈 상태)
                          if (holdings.isEmpty)
                            _EmptyPortfolioStarter(
                              isDark: isDark,
                              onAdd: onAdd,
                              onTrySample: onTrySample,
                            )
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: holdings.length,
                              itemBuilder: (context, index) {
                                final holding = holdings[index];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF262626) : const Color(0xFFF8F6F2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isDark ? const Color(0xFF383838) : const Color(0xFFEBE6DD),
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => onEdit(holding),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        holding.name,
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: 15.5,
                                                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                                          letterSpacing: -0.3,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      const SizedBox(height: 5),
                                                      Wrap(
                                                        spacing: 5,
                                                        runSpacing: 4,
                                                        crossAxisAlignment: WrapCrossAlignment.center,
                                                        children: [
                                                          if (holding.symbol != null && holding.symbol!.isNotEmpty)
                                                            Text(
                                                              holding.symbol!,
                                                              style: TextStyle(
                                                                fontSize: 11.5,
                                                                fontWeight: FontWeight.w500,
                                                                color: isDark ? Colors.grey[400] : const Color(0xFF8E867C),
                                                              ),
                                                            ),
                                                          if (storage.isAllProfilesMode &&
                                                              holding.ownerProfileName != null &&
                                                              holding.ownerProfileName!.isNotEmpty)
                                                            Builder(
                                                              builder: (_) {
                                                                final pIdx = ProfileVisualStyle
                                                                    .indexForProfile(
                                                                  storage.profiles,
                                                                  holding.ownerProfileId,
                                                                );
                                                                final badgeAccent =
                                                                    ProfileVisualStyle
                                                                        .accentAt(
                                                                  pIdx,
                                                                  isDark: isDark,
                                                                );
                                                                return ConstrainedBox(
                                                                  constraints: const BoxConstraints(maxWidth: 112),
                                                                  child: Container(
                                                                    padding: const EdgeInsets
                                                                        .symmetric(
                                                                        horizontal: 6,
                                                                        vertical: 2),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: badgeAccent
                                                                          .withValues(
                                                                              alpha: isDark
                                                                                  ? 0.16
                                                                                  : 0.1),
                                                                      borderRadius:
                                                                          BorderRadius
                                                                              .circular(
                                                                                  4),
                                                                      border: Border.all(
                                                                        color: badgeAccent
                                                                            .withValues(
                                                                                alpha: isDark
                                                                                    ? 0.34
                                                                                    : 0.24),
                                                                        width: 0.5,
                                                                      ),
                                                                    ),
                                                                    child: Text(
                                                                      holding
                                                                          .ownerProfileName!,
                                                                      maxLines: 1,
                                                                      overflow: TextOverflow.ellipsis,
                                                                      style: TextStyle(
                                                                        fontSize: 10,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w700,
                                                                        color:
                                                                            badgeAccent,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: isDark ? const Color(0xFF2E9E82).withValues(alpha: 0.15) : const Color(0xFF176B5B).withValues(alpha: 0.08),
                                                              borderRadius: BorderRadius.circular(4),
                                                              border: Border.all(
                                                                color: isDark ? const Color(0xFF2E9E82).withValues(alpha: 0.3) : const Color(0xFF176B5B).withValues(alpha: 0.22),
                                                                width: 0.5,
                                                             ),
                                                            ),
                                                            child: Text(
                                                              holding.account.label,
                                                              style: TextStyle(
                                                                fontSize: 10,
                                                                fontWeight: FontWeight.w700,
                                                                color: isDark ? const Color(0xFF2E9E82) : const Color(0xFF176B5B),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    if (holding.symbol != null && holding.symbol!.isNotEmpty) ...[
                                                      Material(
                                                        color: Colors.transparent,
                                                        child: InkWell(
                                                          onTap: () => _openStockChartSheet(context, holding),
                                                          borderRadius: BorderRadius.circular(8),
                                                          child: Container(
                                                            width: 30,
                                                            height: 30,
                                                            decoration: BoxDecoration(
                                                              color: isDark ? const Color(0xFF1B3830) : const Color(0xFFE8F5F1),
                                                              borderRadius: BorderRadius.circular(8),
                                                            ),
                                                            child: Icon(
                                                              Icons.show_chart_rounded,
                                                              size: 16,
                                                              color: isDark ? const Color(0xFF38B293) : const Color(0xFF176B5B),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                    ],
                                                    Material(
                                                      color: Colors.transparent,
                                                      child: InkWell(
                                                        onTap: () => onEdit(holding),
                                                        borderRadius: BorderRadius.circular(8),
                                                        child: Container(
                                                          width: 30,
                                                          height: 30,
                                                          decoration: BoxDecoration(
                                                            color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFEDE9E0),
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: Icon(
                                                            Icons.edit_outlined,
                                                            size: 15,
                                                            color: isDark ? Colors.grey[300] : const Color(0xFF6E675E),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Material(
                                                      color: Colors.transparent,
                                                      child: InkWell(
                                                        onTap: () => onDelete(holding),
                                                        borderRadius: BorderRadius.circular(8),
                                                        child: Container(
                                                          width: 30,
                                                          height: 30,
                                                          decoration: BoxDecoration(
                                                            color: isDark ? const Color(0xFF382323) : const Color(0xFFFDECEB),
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: const Icon(
                                                            Icons.delete_outline,
                                                            size: 15,
                                                            color: Color(0xFFE57373),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                Expanded(
                                                  child: holding.type != AssetType.cash
                                                      ? Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Container(
                                                              decoration: BoxDecoration(
                                                                color: isDark
                                                                    ? const Color(0xFF262626)
                                                                    : const Color(0xFFF3EFE6),
                                                                borderRadius: BorderRadius.circular(8),
                                                                border: Border.all(
                                                                  color: isDark
                                                                      ? const Color(0xFF383838)
                                                                      : const Color(0xFFE2DDD2),
                                                                  width: 0.8,
                                                                ),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Material(
                                                                    color: Colors.transparent,
                                                                    child: InkWell(
                                                                      onTap: holding.quantity > 0
                                                                          ? () => onAdjustQuantity(holding, -1)
                                                                          : null,
                                                                      borderRadius: const BorderRadius.horizontal(
                                                                        left: Radius.circular(7),
                                                                      ),
                                                                      child: Padding(
                                                                        padding: const EdgeInsets.symmetric(
                                                                          horizontal: 7,
                                                                          vertical: 4,
                                                                        ),
                                                                        child: Icon(
                                                                          Icons.remove_rounded,
                                                                          size: 14,
                                                                          color: holding.quantity > 0
                                                                              ? (isDark
                                                                                  ? const Color(0xFFE57373)
                                                                                  : const Color(0xFFD9534F))
                                                                              : (isDark
                                                                                  ? Colors.grey[700]
                                                                                  : const Color(0xFFC5BEB3)),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Container(
                                                                    constraints: const BoxConstraints(minWidth: 36),
                                                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                                                    alignment: Alignment.center,
                                                                    child: Text(
                                                                      '${formatQuantity(holding.quantity)}주',
                                                                      style: TextStyle(
                                                                        fontSize: 12,
                                                                        fontWeight: FontWeight.w800,
                                                                        color: isDark
                                                                            ? Colors.white
                                                                            : const Color(0xFF2B2620),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Material(
                                                                    color: Colors.transparent,
                                                                    child: InkWell(
                                                                      onTap: () => onAdjustQuantity(holding, 1),
                                                                      borderRadius: const BorderRadius.horizontal(
                                                                        right: Radius.circular(7),
                                                                      ),
                                                                      child: Padding(
                                                                        padding: const EdgeInsets.symmetric(
                                                                          horizontal: 7,
                                                                          vertical: 4,
                                                                        ),
                                                                        child: Icon(
                                                                          Icons.add_rounded,
                                                                          size: 14,
                                                                          color: isDark
                                                                              ? const Color(0xFF38B293)
                                                                              : const Color(0xFF176B5B),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            const SizedBox(width: 8),
                                                            Flexible(
                                                              child: Text(
                                                                holding.formatOriginalPrice(),
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight: FontWeight.w500,
                                                                  color: isDark
                                                                      ? Colors.grey[500]
                                                                      : const Color(0xFF8E867C),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        )
                                                      : Text(
                                                          '현금 자산',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w500,
                                                            color: isDark
                                                                ? Colors.grey[400]
                                                                : const Color(0xFF7A7265),
                                                          ),
                                                        ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  showForeignInKrw
                                                      ? holding.formatValueInKrw()
                                                      : holding.formatOriginalValue(),
                                                  style: TextStyle(
                                                    color: isDark ? const Color(0xFF2E9E82) : Theme.of(context).colorScheme.primary,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 15.5,
                                                    letterSpacing: -0.2,
                                                  ),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. 오늘의 종목 브리핑 (포트폴리오 뉴스 캐러셀)
                    PortfolioNewsCarousel(key: portfolioNewsKey, holdings: holdings),
                    const SizedBox(height: 16),

                    // 5. 자산 비중 분석 (자산군별 / 계좌별 분석 통합 카드)
                    PortfolioAllocationCard(
                      holdings: holdings,
                      lastExchangeRate: lastExchangeRate,
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  void _openStockChartSheet(BuildContext context, Holding holding) {
    if (holding.symbol == null || holding.symbol!.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StockHistoryChartSheet(
        holding: holding,
      ),
    );
  }
}

class _TotalWealthHeroCard extends StatefulWidget {
  const _TotalWealthHeroCard({
    required this.holdings,
    required this.currentValue,
    required this.lastSyncedAt,
    required this.lastExchangeRate,
    required this.isSyncing,
    this.isAllProfilesMode = false,
    required this.onRefresh,
    required this.onAdd,
  });

  final List<Holding> holdings;
  final double currentValue;
  final DateTime? lastSyncedAt;
  final double lastExchangeRate;
  final bool isSyncing;
  final bool isAllProfilesMode;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;

  @override
  State<_TotalWealthHeroCard> createState() => _TotalWealthHeroCardState();
}

class _TotalWealthHeroCardState extends State<_TotalWealthHeroCard> {
  bool _hideAmounts = false;

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final holdings = widget.holdings;

    double generalValue = 0.0;
    double taxAdvValue = 0.0;

    for (final h in holdings) {
      final val = h.value;
      if (h.account == AccountType.isa ||
          h.account == AccountType.pension ||
          h.account == AccountType.irp) {
        taxAdvValue += val;
      } else {
        generalValue += val;
      }
    }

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
          // 은은한 우측 상단 라이트 오브 장식
          Positioned(
            top: -36,
            right: -28,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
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
                // ── 상단 라벨 & 유틸 버튼 (금액 숨김 / 시세 새로고침) ──
                Row(
                  children: [
                    Text(
                      widget.isAllProfilesMode ? '가족·전체 합산 자산' : '총 자산',
                      style: const TextStyle(
                        color: Color(0xFFD6EBE6),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 2),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        showModernHelpDialog(
                          context: context,
                          title: '총 자산 산출 기준',
                          badge: '내 자산 가이드',
                          icon: Icons.account_balance_wallet_outlined,
                          content:
                              '• 실시간 시세 합산: 등록된 모든 계좌(일반, ISA, IRP, 연금저축)의 국내·해외 주식 및 ETF를 실시간 평가액으로 합산 집계합니다.\n'
                              '• 실시간 환율 반영: 해외 주식 및 미국 달러(USD) 자산은 야후 파이낸스 실시간 환율을 기준으로 원화 환산됩니다.\n'
                              '• 안전한 로컬 저장: 사용자의 모든 계좌 및 자산 데이터는 외부 서버에 전송되지 않고 기기 내부에 보관됩니다.',
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.help_outline_rounded,
                          size: 14.5,
                          color: Color(0xFFBDE0D8),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // 금액 숨기기(프라이버시) 버튼
                    Material(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _hideAmounts = !_hideAmounts),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Icon(
                            _hideAmounts
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // 시세 새로고침 버튼
                    Material(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap:
                            widget.isSyncing ? null : () => widget.onRefresh(),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: widget.isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                  color: Colors.white.withValues(alpha: 0.92),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── 총 자산 금액 메인 숫자 ──
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _hideAmounts
                        ? '₩ ••••••••'
                        : (holdings.isEmpty
                            ? '₩0'
                            : formatCurrencyFull(widget.currentValue)),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.8,
                      fontFeatures: _tabular,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // ── 환율 & 동기화 시각 한 줄 컴팩트 정보 ──
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.currency_exchange_rounded,
                            size: 11.5,
                            color: Color(0xFFD6EBE6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'USD ${formatCurrency(widget.lastExchangeRate)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFE6F4F0),
                              fontFeatures: _tabular,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.lastSyncedAt != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 11.5,
                            color: Color(0xFFB5D8D0),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${formatTime(widget.lastSyncedAt!)} 동기화',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFFB5D8D0),
                              fontFeatures: _tabular,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 하단 글래스 요약 바 (일반계좌 / 절세계좌 / 보유 종목) ──
                if (holdings.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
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
                          child: _buildMiniMetric(
                            label: '일반계좌',
                            value: _hideAmounts
                                ? '••••'
                                : formatCurrency(generalValue),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        Expanded(
                          child: _buildMiniMetric(
                            label: '절세계좌',
                            value: _hideAmounts
                                ? '••••'
                                : formatCurrency(taxAdvValue),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        Expanded(
                          child: _buildMiniMetric(
                            label: '보유 종목',
                            value: '${holdings.length}개',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Material(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: widget.onAdd,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 18,
                              color: Color(0xFFE6F4F0),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                '첫 자산을 등록하면 배당·시뮬레이션·절세 분석이 자동 연동됩니다.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFE6F4F0),
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric({
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFFBBDCD5),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPortfolioStarter extends StatelessWidget {
  const _EmptyPortfolioStarter({
    required this.isDark,
    required this.onAdd,
    this.onTrySample,
  });

  final bool isDark;
  final VoidCallback onAdd;
  final VoidCallback? onTrySample;

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    final borderColor =
        isDark ? const Color(0xFF333333) : const Color(0xFFE5E0D7);

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 12),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF15453A), Color(0xFF1E6354)]
                    : const [Color(0xFFE7F5F1), Color(0xFFD4ECE5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: isDark ? 0.28 : 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.add_chart_rounded,
              size: 27,
              color: emeraldAccent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '나만의 포트폴리오를 시작해 보세요',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '로그인·마이데이터 없이 보유 종목만 등록하면\n배당 달력과 은퇴 시뮬레이션이 자동 완성됩니다.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.48,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                '첫 자산 등록하기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          if (onTrySample != null) ...[
            const SizedBox(height: 9),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTrySample,
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 11.5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF182F29)
                        : const Color(0xFFF3F8F6),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: emeraldAccent.withValues(alpha: 0.34),
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 15.5,
                        color: emeraldAccent,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '인기 배당 포트폴리오 10초 미리보기',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: emeraldAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF242424)
                    : const Color(0xFFF7F5F0),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor, width: 0.7),
              ),
              child: Text(
                '체험 데이터는 기기에 저장되지 않으며 언제든 바로 종료할 수 있어요',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: mutedText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── 시뮬레이션 탭 ────────────────────────────────────────

