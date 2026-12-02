import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'formatters.dart';
import 'models.dart';

/// 앱 전반에서 프로필별로 일관되게 사용하는 프리미엄 액센트 팔레트
class ProfileVisualStyle {
  ProfileVisualStyle._();

  static const List<List<Color>> avatarGradients = [
    [Color(0xFF13584B), Color(0xFF1F806D)], // 딥 에메랄드
    [Color(0xFF1D4ED8), Color(0xFF3B82F6)], // 로열 블루
    [Color(0xFFB45309), Color(0xFFD99416)], // 앰버 골드
    [Color(0xFF6D28D9), Color(0xFF8B5CF6)], // 로열 바이올렛
    [Color(0xFFBE185D), Color(0xFFEC4899)], // 로즈 핑크
    [Color(0xFF0F766E), Color(0xFF14B8A6)], // 틸
  ];

  static const List<Color> accentColors = [
    Color(0xFF176B5B),
    Color(0xFF2563EB),
    Color(0xFFD99416),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF0D9488),
  ];

  static const List<Color> darkAccentColors = [
    Color(0xFF34D399),
    Color(0xFF60A5FA),
    Color(0xFFFBBF24),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
    Color(0xFF2DD4BF),
  ];

  static int indexForProfile(List<Profile> profiles, String? profileId) {
    if (profileId == null || profiles.isEmpty) return 0;
    final idx = profiles.indexWhere((p) => p.id == profileId);
    return idx >= 0 ? idx : 0;
  }

  static List<Color> gradientAt(int index) =>
      avatarGradients[index % avatarGradients.length];

  static Color accentAt(int index, {bool isDark = false}) => isDark
      ? darkAccentColors[index % darkAccentColors.length]
      : accentColors[index % accentColors.length];

  static String initialFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P';
    return trimmed.characters.first.toUpperCase();
  }
}

/// 프로필 사진 또는 고급 그라디언트 이니셜 아바타 위젯
class ProfileAvatarBadge extends StatelessWidget {
  const ProfileAvatarBadge({
    super.key,
    required this.name,
    required this.colorIndex,
    this.avatarAbsPath,
    this.size = 44,
    this.borderRadius,
    this.isCircle = true,
    this.showActiveRing = false,
    this.ringColor,
    this.fontSize,
  });

  final String name;
  final int colorIndex;
  final String? avatarAbsPath;
  final double size;
  final double? borderRadius;
  final bool isCircle;
  final bool showActiveRing;
  final Color? ringColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final hasAvatar =
        avatarAbsPath != null && File(avatarAbsPath!).existsSync();
    final gradientColors = ProfileVisualStyle.gradientAt(colorIndex);
    final effectiveRadius =
        isCircle ? size / 2 : (borderRadius ?? size * 0.28);

    final inner = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: hasAvatar
            ? null
            : LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(effectiveRadius),
        image: hasAvatar
            ? DecorationImage(
                image: FileImage(File(avatarAbsPath!)),
                fit: BoxFit.cover,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: !hasAvatar
          ? Center(
              child: Text(
                ProfileVisualStyle.initialFor(name),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize ?? (size * 0.4),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            )
          : null,
    );

    if (!showActiveRing) return inner;

    final activeColor = ringColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius:
            isCircle ? null : BorderRadius.circular(effectiveRadius + 2.5),
        border: Border.all(color: activeColor, width: 2),
      ),
      child: inner,
    );
  }
}

/// 프로필 전환 및 전체 합산 보기 선택 바텀시트
class ProfileSelectionSheet extends StatefulWidget {
  final StorageService storage;
  final ValueChanged<String> onProfileSelected;
  final VoidCallback onProfileAdded;
  final VoidCallback onProfileEdited;

  const ProfileSelectionSheet({
    super.key,
    required this.storage,
    required this.onProfileSelected,
    required this.onProfileAdded,
    required this.onProfileEdited,
  });

  @override
  State<ProfileSelectionSheet> createState() => _ProfileSelectionSheetState();
}

class _ProfileSelectionSheetState extends State<ProfileSelectionSheet> {
  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final profiles = widget.storage.profiles;
    final activeId = widget.storage.activeProfileId;
    final isAllActive = widget.storage.isAllProfilesMode;

    final List<({Profile profile, double total, int count})> summaries = [
      for (final p in profiles)
        () {
          final items =
              widget.storage.loadHoldingsForProfile(p.id, profileName: p.name);
          final total = items.fold(0.0, (sum, h) => sum + h.value);
          return (profile: p, total: total, count: items.length);
        }(),
    ];
    final combinedTotal =
        summaries.fold(0.0, (sum, item) => sum + item.total);
    final combinedCount =
        summaries.fold(0, (sum, item) => sum + item.count);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;
    final surfaceBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final subSurface =
        isDark ? const Color(0xFF242424) : const Color(0xFFF7F5F0);
    final borderColor =
        isDark ? const Color(0xFF323232) : const Color(0xFFE6E1D8);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final mediaQuery = MediaQuery.of(context);
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
    final maxListHeight = math.min(mediaQuery.size.height * 0.42, 320.0);

    return Container(
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + systemBottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 상단 드래그 핸들 ──
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : const Color(0xFFDDD8CE),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // ── 시트 헤더 ──
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [Color(0xFF164A3F), Color(0xFF1E6657)]
                        : const [Color(0xFFE6F4F0), Color(0xFFD6EDE7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.switch_account_rounded,
                  size: 19,
                  color: emeraldAccent,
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
                          '프로필 전환',
                          style: TextStyle(
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF0ECE3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${profiles.length}개',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: mutedText,
                              fontFeatures: _tabular,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '가족·목적별 포트폴리오를 한눈에 비교하고 전환하세요',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: isDark
                    ? const Color(0xFF282828)
                    : const Color(0xFFF3EFE7),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: mutedText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── 전체 프로필 합산 보기 프리미엄 카드 ──
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onProfileSelected(StorageService.allProfilesId);
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: isAllActive
                      ? LinearGradient(
                          colors: isDark
                              ? const [
                                  Color(0xFF0E3E35),
                                  Color(0xFF15574B),
                                  Color(0xFF1D7362),
                                ]
                              : const [
                                  Color(0xFF104D42),
                                  Color(0xFF166758),
                                  Color(0xFF1F806D),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isAllActive ? null : subSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isAllActive
                        ? Colors.white.withValues(alpha: 0.12)
                        : borderColor,
                    width: 1,
                  ),
                  boxShadow: isAllActive
                      ? [
                          BoxShadow(
                            color: const Color(0xFF115246)
                                .withValues(alpha: isDark ? 0.4 : 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Stack(
                  children: [
                    if (isAllActive)
                      Positioned(
                        top: -32,
                        right: -24,
                        child: IgnorePointer(
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.14),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(15, 14, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isAllActive
                                      ? Colors.white.withValues(alpha: 0.16)
                                      : primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: isAllActive
                                        ? Colors.white.withValues(alpha: 0.2)
                                        : primaryColor.withValues(alpha: 0.18),
                                    width: 0.8,
                                  ),
                                ),
                                child: Icon(
                                  Icons.groups_rounded,
                                  size: 22,
                                  color: isAllActive
                                      ? Colors.white
                                      : emeraldAccent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            '가족·전체 프로필 합산',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.3,
                                              color: isAllActive
                                                  ? Colors.white
                                                  : (isDark
                                                      ? Colors.white
                                                      : const Color(
                                                          0xFF1A1A1A)),
                                            ),
                                          ),
                                        ),
                                        if (isAllActive) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2.5),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              '적용 중',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      profiles.length > 1
                                          ? '${profiles.length}개 프로필 · 총 $combinedCount개 종목 통합 분석'
                                          : '가족 계좌 추가 시 자산·배당·은퇴를 통합 분석',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: isAllActive
                                            ? const Color(0xFFD2EBE5)
                                            : mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isAllActive
                                    ? Icons.check_circle_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: isAllActive ? 21 : 14,
                                color: isAllActive
                                    ? const Color(0xFF86EFAC)
                                    : mutedText,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 9),
                            decoration: BoxDecoration(
                              color: isAllActive
                                  ? Colors.white.withValues(alpha: 0.11)
                                  : (isDark
                                      ? const Color(0xFF1D1D1D)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isAllActive
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : borderColor.withValues(alpha: 0.8),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              children: [
                                _buildMiniAvatarStack(
                                  profiles,
                                  isDark: isDark,
                                  onDarkBanner: isAllActive,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '통합 자산',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isAllActive
                                        ? const Color(0xFFC8E5DE)
                                        : mutedText,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  formatCurrencyFull(combinedTotal),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                    color: isAllActive
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white
                                            : const Color(0xFF1A1A1A)),
                                    fontFeatures: _tabular,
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
              ),
            ),
          ),
          const SizedBox(height: 18),

          // ── 개별 프로필 섹션 타이틀 ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '개별 프로필',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: mutedText,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                '편집 아이콘으로 이름·사진 변경',
                style: TextStyle(
                  fontSize: 11,
                  color: mutedText.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── 개별 프로필 세로 카드 리스트 ──
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxListHeight),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: summaries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = summaries[index];
                final profile = item.profile;
                final isActive = !isAllActive && profile.id == activeId;
                final avatarAbsPath =
                    widget.storage.getAvatarAbsolutePath(profile.avatarPath);
                final accent = ProfileVisualStyle.accentAt(index, isDark: isDark);
                final sharePct = combinedTotal > 0
                    ? (item.total / combinedTotal) * 100.0
                    : 0.0;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onProfileSelected(profile.id);
                    },
                    borderRadius: BorderRadius.circular(15),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
                      decoration: BoxDecoration(
                        color: isActive
                            ? (isDark
                                ? const Color(0xFF17312B)
                                : const Color(0xFFEEF7F4))
                            : subSurface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: isActive
                              ? emeraldAccent.withValues(alpha: 0.65)
                              : borderColor,
                          width: isActive ? 1.3 : 0.85,
                        ),
                      ),
                      child: Row(
                        children: [
                          ProfileAvatarBadge(
                            name: profile.name,
                            colorIndex: index,
                            avatarAbsPath: avatarAbsPath,
                            size: 42,
                            showActiveRing: isActive,
                            ringColor: emeraldAccent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        profile.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.25,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF1A1A1A),
                                        ),
                                      ),
                                    ),
                                    if (isActive) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: emeraldAccent
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '선택됨',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: emeraldAccent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      '${item.count}개 종목',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: mutedText,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (combinedTotal > 0) ...[
                                      Text(
                                        '  ·  ',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color:
                                              mutedText.withValues(alpha: 0.6),
                                        ),
                                      ),
                                      Text(
                                        '비중 ${sharePct.toStringAsFixed(1)}%',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: accent,
                                          fontFeatures: _tabular,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (combinedTotal > 0 && profiles.length > 1) ...[
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: (sharePct / 100.0).clamp(0.0, 1.0),
                                      minHeight: 3.5,
                                      backgroundColor: isDark
                                          ? Colors.white.withValues(alpha: 0.08)
                                          : const Color(0xFFE6E1D7),
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(accent),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatCurrencyFull(item.total),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1A1A1A),
                                  fontFeatures: _tabular,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Material(
                                color: isDark
                                    ? const Color(0xFF2E2E2E)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    final edited = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => EditProfileDialog(
                                        profile: profile,
                                        storage: widget.storage,
                                        colorIndex: index,
                                      ),
                                    );
                                    if (edited == true && mounted) {
                                      setState(() {});
                                      widget.onProfileEdited();
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: borderColor,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.edit_outlined,
                                          size: 11.5,
                                          color: mutedText,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '편집',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: mutedText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
          ),
          const SizedBox(height: 14),

          // ── 새 프로필 추가 풀와이드 버튼 ──
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onProfileAdded();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF172D27)
                      : const Color(0xFFEFF7F4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: emeraldAccent.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4.5),
                      decoration: BoxDecoration(
                        color: emeraldAccent.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 16,
                        color: emeraldAccent,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      '새 프로필 추가하기',
                      style: TextStyle(
                        fontSize: 14,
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
        ],
      ),
    );
  }

  Widget _buildMiniAvatarStack(
    List<Profile> profiles, {
    required bool isDark,
    required bool onDarkBanner,
  }) {
    final visible = profiles.take(3).toList();
    final extraCount = profiles.length - visible.length;
    final totalSlots = visible.length + (extraCount > 0 ? 1 : 0);
    const double avatarSize = 24;
    const double overlap = 16;
    final double stackWidth =
        totalSlots <= 1 ? avatarSize : avatarSize + (totalSlots - 1) * overlap;
    final ringBg = onDarkBanner
        ? const Color(0xFF176153)
        : (isDark ? const Color(0xFF1D1D1D) : Colors.white);

    return SizedBox(
      width: stackWidth,
      height: avatarSize,
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              left: i * overlap,
              child: Container(
                width: avatarSize,
                height: avatarSize,
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: ringBg,
                  shape: BoxShape.circle,
                ),
                child: ProfileAvatarBadge(
                  name: visible[i].name,
                  colorIndex: i,
                  avatarAbsPath: widget.storage
                      .getAvatarAbsolutePath(visible[i].avatarPath),
                  size: avatarSize - 3,
                  fontSize: 9.5,
                ),
              ),
            ),
          if (extraCount > 0)
            Positioned(
              left: visible.length * overlap,
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: onDarkBanner
                      ? Colors.white.withValues(alpha: 0.25)
                      : (isDark
                          ? const Color(0xFF333333)
                          : const Color(0xFFE7E2D8)),
                  shape: BoxShape.circle,
                  border: Border.all(color: ringBg, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    '+$extraCount',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: onDarkBanner
                          ? Colors.white
                          : (isDark
                              ? Colors.white70
                              : const Color(0xFF5A5349)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 전체 합산 모드에서 새 자산 추가 시 저장할 대상 프로필 선택 바텀시트
class TargetProfilePickerSheet extends StatelessWidget {
  const TargetProfilePickerSheet({
    super.key,
    required this.storage,
  });

  final StorageService storage;
  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final profiles = storage.profiles;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;
    final surfaceBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final subSurface =
        isDark ? const Color(0xFF242424) : const Color(0xFFF7F5F0);
    final borderColor =
        isDark ? const Color(0xFF323232) : const Color(0xFFE6E1D8);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final mediaQuery = MediaQuery.of(context);
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
    final maxListHeight = math.min(mediaQuery.size.height * 0.45, 340.0);

    return Container(
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + systemBottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : const Color(0xFFDDD8CE),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.5),
                decoration: BoxDecoration(
                  color: emeraldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.add_business_rounded,
                  size: 19,
                  color: emeraldAccent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '어느 프로필에 추가할까요?',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.35,
                        color:
                            isDark ? Colors.white : const Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '전체 합산 모드입니다. 자산을 저장할 프로필을 선택하세요',
                      style: TextStyle(fontSize: 11.5, color: mutedText),
                    ),
                  ],
                ),
              ),
              Material(
                color: isDark
                    ? const Color(0xFF282828)
                    : const Color(0xFFF3EFE7),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: mutedText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxListHeight),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: profiles.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final profile = profiles[index];
                final items = storage.loadHoldingsForProfile(
                  profile.id,
                  profileName: profile.name,
                );
                final total = items.fold(0.0, (sum, h) => sum + h.value);
                final avatarAbsPath =
                    storage.getAvatarAbsolutePath(profile.avatarPath);

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, profile);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        color: subSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor, width: 0.85),
                      ),
                      child: Row(
                        children: [
                          ProfileAvatarBadge(
                            name: profile.name,
                            colorIndex: index,
                            avatarAbsPath: avatarAbsPath,
                            size: 38,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF1A1A1A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${items.length}개 종목 보유',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatCurrencyFull(total),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              fontFeatures: _tabular,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 19,
                            color: mutedText,
                          ),
                        ],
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

/// 프로필 편집 팝업 (프리미엄 커스텀 다이얼로그)
class EditProfileDialog extends StatelessWidget {
  final Profile profile;
  final StorageService storage;
  final int? colorIndex;

  const EditProfileDialog({
    super.key,
    required this.profile,
    required this.storage,
    this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedIndex = colorIndex ??
        ProfileVisualStyle.indexForProfile(storage.profiles, profile.id);
    return _ProfileEditorDialog(
      storage: storage,
      initialName: profile.name,
      initialAvatarPath: profile.avatarPath,
      colorIndex: resolvedIndex,
      isEdit: true,
      onSubmit: (name, avatarPath) {
        final profiles = storage.profiles;
        final index = profiles.indexWhere((p) => p.id == profile.id);
        if (index != -1) {
          profiles[index].name = name;
          profiles[index].avatarPath = avatarPath;
          storage.saveProfiles(profiles);
          Navigator.pop(context, true);
        }
      },
    );
  }
}

/// 새 프로필 추가 팝업 (프리미엄 커스텀 다이얼로그)
class AddProfileDialog extends StatelessWidget {
  final StorageService storage;

  const AddProfileDialog({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return _ProfileEditorDialog(
      storage: storage,
      initialName: '',
      initialAvatarPath: null,
      colorIndex: storage.profiles.length,
      isEdit: false,
      onSubmit: (name, avatarPath) {
        final profiles = storage.profiles;
        final newId = DateTime.now().millisecondsSinceEpoch.toString();
        final newProfile =
            Profile(id: newId, name: name, avatarPath: avatarPath);
        profiles.add(newProfile);
        storage.saveProfiles(profiles);
        Navigator.pop(context, newId);
      },
    );
  }
}

/// 프로필 추가·편집 공통 프리미엄 다이얼로그
class _ProfileEditorDialog extends StatefulWidget {
  const _ProfileEditorDialog({
    required this.storage,
    required this.initialName,
    required this.initialAvatarPath,
    required this.colorIndex,
    required this.isEdit,
    required this.onSubmit,
  });

  final StorageService storage;
  final String initialName;
  final String? initialAvatarPath;
  final int colorIndex;
  final bool isEdit;
  final void Function(String name, String? avatarPath) onSubmit;

  @override
  State<_ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends State<_ProfileEditorDialog> {
  static const List<String> _quickSuggestions = [
    '배우자',
    '자녀 계좌',
    '가족 공동',
    '은퇴 자산',
    '비상금',
  ];

  late final TextEditingController _nameController;
  String? _avatarPath;
  bool _isPickingImage = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _avatarPath = widget.initialAvatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
        await File(pickedFile.path).copy('${appDir.path}/$fileName');

        if (mounted) {
          setState(() {
            _avatarPath = fileName;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  void _handleSubmit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.mediumImpact();
    widget.onSubmit(name, _avatarPath);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;
    final dialogBg = isDark ? const Color(0xFF1D1D1D) : Colors.white;
    final inputBg = isDark ? const Color(0xFF262626) : const Color(0xFFF7F5F0);
    final borderColor =
        isDark ? const Color(0xFF343434) : const Color(0xFFE5E0D7);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final avatarAbsPath = widget.storage.getAvatarAbsolutePath(_avatarPath);
    final hasAvatar =
        avatarAbsPath != null && File(avatarAbsPath).existsSync();
    final trimmedName = _nameController.text.trim();
    final canSubmit = trimmedName.isNotEmpty;
    final gradientColors = ProfileVisualStyle.gradientAt(widget.colorIndex);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.18),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 상단 프리미엄 에메랄드 헤더 ──
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 14, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? const [Color(0xFF133A32), Color(0xFF194F44)]
                            : const [Color(0xFF104D42), Color(0xFF197060)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 0.8,
                            ),
                          ),
                          child: Icon(
                            widget.isEdit
                                ? Icons.manage_accounts_rounded
                                : Icons.person_add_alt_1_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isEdit ? '프로필 편집' : '새 프로필 추가',
                                style: const TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.35,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.isEdit
                                    ? '프로필 이름과 대표 이미지를 변경합니다'
                                    : '가족·목적별 자산을 분리하고 합산 관리하세요',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFFCDE7E1),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              Navigator.pop(context, widget.isEdit ? false : null),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: Colors.white.withValues(alpha: 0.82),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                        ),
                      ],
                    ),
                  ),

                  // ── 본문 영역 ──
                  ColoredBox(
                    color: dialogBg,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── 아바타 프리뷰 & 사진 선택 ──
                      Center(
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: _pickImage,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3.5),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          gradientColors.first
                                              .withValues(alpha: 0.85),
                                          gradientColors.last
                                              .withValues(alpha: 0.5),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                    child: Container(
                                      width: 82,
                                      height: 82,
                                      decoration: BoxDecoration(
                                        color: dialogBg,
                                        shape: BoxShape.circle,
                                      ),
                                      padding: const EdgeInsets.all(2.5),
                                      child: hasAvatar
                                          ? ClipOval(
                                              child: Image.file(
                                                File(avatarAbsPath),
                                                fit: BoxFit.cover,
                                                width: 77,
                                                height: 77,
                                              ),
                                            )
                                          : Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: gradientColors,
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: trimmedName.isNotEmpty
                                                    ? Text(
                                                        ProfileVisualStyle
                                                            .initialFor(
                                                                trimmedName),
                                                        style: const TextStyle(
                                                          fontSize: 30,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : Icon(
                                                        Icons
                                                            .add_a_photo_rounded,
                                                        size: 28,
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.92),
                                                      ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  Positioned(
                                    right: -1,
                                    bottom: -1,
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: primaryColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: dialogBg,
                                          width: 2.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.2),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 13.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: _pickImage,
                                  child: Text(
                                    hasAvatar ? '사진 변경' : '프로필 사진 등록 (선택)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: emeraldAccent,
                                    ),
                                  ),
                                ),
                                if (hasAvatar) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text(
                                      '·',
                                      style: TextStyle(color: mutedText),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _avatarPath = null),
                                    child: Text(
                                      '기본 아이콘',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: mutedText,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── 프로필 이름 입력 ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '프로필 이름',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.grey[200]
                                  : const Color(0xFF2C2A27),
                            ),
                          ),
                          Text(
                            '${trimmedName.length}/16',
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedText,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _nameController,
                        autofocus: !widget.isEdit,
                        maxLength: 16,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _handleSubmit(),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1A1A1A),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '예: 배우자, 자녀 계좌, 비상금',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: mutedText.withValues(alpha: 0.75),
                          ),
                          filled: true,
                          fillColor: inputBg,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
                          prefixIcon: Icon(
                            Icons.badge_outlined,
                            size: 19,
                            color: emeraldAccent,
                          ),
                          suffixIcon: _nameController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _nameController.clear();
                                    setState(() {});
                                  },
                                  icon: Icon(
                                    Icons.cancel_rounded,
                                    size: 17,
                                    color: mutedText,
                                  ),
                                )
                              : null,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide:
                                BorderSide(color: borderColor, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide(
                              color: emeraldAccent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      // ── 새 프로필 추가 시 빠른 추천 태그 ──
                      if (!widget.isEdit) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _quickSuggestions.map((label) {
                            final selected = trimmedName == label;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _nameController.text = label;
                                _nameController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: label.length),
                                );
                                setState(() {});
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5.5),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? emeraldAccent.withValues(alpha: 0.16)
                                      : inputBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? emeraldAccent
                                        : borderColor,
                                    width: selected ? 1.1 : 0.8,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color:
                                        selected ? emeraldAccent : mutedText,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 22),

                      // ── 하단 액션 버튼 ──
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 46,
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(
                                    context, widget.isEdit ? false : null),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: mutedText,
                                  side: BorderSide(color: borderColor),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: const Text(
                                  '취소',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 46,
                              child: FilledButton(
                                onPressed: canSubmit ? _handleSubmit : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  disabledBackgroundColor: isDark
                                      ? const Color(0xFF2D2D2D)
                                      : const Color(0xFFE4DFD6),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(
                                  widget.isEdit ? '변경사항 저장' : '프로필 추가',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      ],
                    ),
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
