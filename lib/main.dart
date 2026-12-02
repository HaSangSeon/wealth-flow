import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:home_widget/home_widget.dart';
import 'package:url_launcher/url_launcher.dart';
import 'formatters.dart';
import 'dividend.dart';
import 'models.dart';
import 'payment_service.dart';
import 'premium.dart';
import 'yahoo_finance_service.dart';
import 'ad_service.dart';
import 'stock_chart_sheet.dart';
import 'asset_tab.dart';
import 'simulation_tab.dart';
import 'pension_tax_tab.dart';
import 'holding_form_sheet.dart';
import 'quantity_adjustment_sheet.dart';
import 'asset_history.dart';
import 'profile_sheet.dart';
import 'sample_portfolio.dart';
import 'portfolio_allocation_card.dart';
import 'portfolio_news_carousel.dart';

import 'stock_alert_service.dart';
import 'common_widgets.dart';

// ─── 앱 진입점 ────────────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  HomeWidget.setAppGroupId('group.com.hadoseo.wealthflow');
  await Hive.initFlutter();
  final storage = StorageService();
  await storage.init();
  
  try {
    await PaymentService.initialize(storage);
    await AdService.initialize();
    await StockAlertService.initialize(storage);
  } catch (e) {
    debugPrint("Failed to initialize services: $e");
  }
  
  themeNotifier = ValueNotifier<ThemeMode>(
    ThemeMode.values[storage.themeMode],
  );

  runApp(WealthFlowApp(storage: storage));
}

// ─── 앱 루트 ──────────────────────────────────────────────

class WealthFlowApp extends StatelessWidget {
  const WealthFlowApp({super.key, required this.storage});

  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '웰스플로우',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B5B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F4EF),
        fontFamily: 'Roboto',
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE5E0D7)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF26A68A),
          brightness: Brightness.dark,
          surface: const Color(0xFF121212),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        fontFamily: 'Roboto',
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFF2C2C2C)),
          ),
        ),
      ),
      themeMode: currentMode,
      home: SplashScreen(storage: storage),
    ));
  }
}

// ─── 부드러운 스플래시 화면 ──────────────────────────────────

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.storage});

  final StorageService storage;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // 2초 동안 스플래시 유지 후 메인/온보딩 화면으로 부드럽게 페이드 전환
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                widget.storage.isOnboardingComplete
                    ? MainNavigationScreen(storage: widget.storage)
                    : OnboardingScreen(storage: widget.storage),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF084C3D), // 프리미엄 딥에메랄드 그린 매칭
      body: Center(
        child: Image.asset(
          'assets/launch_logo.png',
          width: 341,
          height: 341,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

// ─── 온보딩 화면 ──────────────────────────────────────────

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.storage});

  final StorageService storage;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _OnboardingPage(
      badge: '배당 캘린더',
      visual: _DividendMockVisual(),
      title: '잠든 사이에도\n돈이 들어오는 마법',
      description:
          '보유 주식의 배당금이 언제, 얼마나 들어오는지 한눈에 확인하세요.\n국내·해외 주식과 ETF의 12개월 배당 달력이 자동 완성됩니다.',
    ),
    _OnboardingPage(
      badge: '복리 · 은퇴 시뮬레이션',
      visual: _CompoundMockVisual(),
      title: '복리의 마법으로\n미래 자산 미리보기',
      description:
          '매월 적립금과 배당 재투자의 힘을 그래프로 확인하세요.\n은퇴 목표 금액까지 몇 년이 걸리는지 직관적으로 계산해 드립니다.',
    ),
    _OnboardingPage(
      badge: '프라이빗 · 가족 자산관리',
      visual: _PrivacyMockVisual(),
      title: '로그인·연동 없이\n1분 만에 시작하는 자산관리',
      description:
          '불안한 마이데이터 연동 없이 내 기기에만 안전하게 보관됩니다.\n가족·목적별 프로필을 나누고 전체 자산도 한 번에 합산해 보세요.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish({bool startInDemoMode = false}) {
    HapticFeedback.mediumImpact();
    widget.storage.isOnboardingComplete = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MainNavigationScreen(
          storage: widget.storage,
          startInDemoMode: startInDemoMode,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 320),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;
    final dotColor = isDark ? const Color(0xFF3A3835) : const Color(0xFFD5CFC4);
    final skipColor = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    final isLastPage = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF6F4EF),
      body: SafeArea(
        child: Column(
          children: [
            // ── 상단 바 (브랜드 마크 + 우측 고정 건너뛰기) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF104D42), Color(0xFF1E7B69)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.auto_graph_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'WealthFlow',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.9)
                              : const Color(0xFF1E2925),
                        ),
                      ),
                    ],
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isLastPage ? 0.0 : 1.0,
                    child: IgnorePointer(
                      ignoring: isLastPage,
                      child: TextButton(
                        onPressed: () => _finish(),
                        style: TextButton.styleFrom(
                          foregroundColor: skipColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          '건너뛰기',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── 슬라이드 콘텐츠 ──
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) {
                  HapticFeedback.selectionClick();
                  setState(() => _page = i);
                },
                children: _pages,
              ),
            ),

            // ── 하단 인디케이터 + 고정 높이 CTA 영역 ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _page == i ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _page == i ? emeraldAccent : dotColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: !isLastPage
                          ? () => _controller.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              )
                          : () => _finish(),
                      style: FilledButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            !isLastPage ? '다음' : '내 자산으로 시작하기',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (!isLastPage) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // 마지막 페이지: 샘플 포트폴리오 바로 체험 버튼 / 이전 페이지: 레이아웃 높이 일정 유지
                  SizedBox(
                    height: 46,
                    width: double.infinity,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: isLastPage
                          ? Material(
                              key: const ValueKey('demo_cta'),
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _finish(startInDemoMode: true),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  width: double.infinity,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF182F29)
                                        : const Color(0xFFEBF5F1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color:
                                          emeraldAccent.withValues(alpha: 0.36),
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 16,
                                        color: emeraldAccent,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        '샘플 포트폴리오로 먼저 둘러보기',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                          color: emeraldAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              key: const ValueKey('step_hint'),
                              child: Text(
                                '${_page + 1} / ${_pages.length}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: skipColor.withValues(alpha: 0.7),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.badge,
    required this.visual,
    required this.title,
    required this.description,
  });

  final String badge;
  final Widget visual;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0.0, constraints.maxHeight - 16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 230,
                  child: Center(child: visual),
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 11, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: emeraldAccent.withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: emeraldAccent,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 24.5,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF1C1B19),
                    height: 1.32,
                    letterSpacing: -0.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.grey[400] : const Color(0xFF6E675E),
                    height: 1.58,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DividendMockVisual extends StatelessWidget {
  const _DividendMockVisual();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1F1F1F) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF303030) : const Color(0xFFE7E2D8);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
    const barHeights = [22.0, 18.0, 44.0, 26.0, 20.0, 48.0];
    const barMonths = ['1월', '2월', '3월', '4월', '5월', '6월'];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.09),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 276,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 상단 딥 에메랄드 배당 요약 헤더
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF104D42), Color(0xFF1A7261)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '월 평균 예상 배당금',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFC8E5DE),
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          '₩482,000',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.trending_up_rounded,
                              size: 12, color: Color(0xFF86EFAC)),
                          SizedBox(width: 3),
                          Text(
                            '연 4.2%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // 하단 6개월 미니 배당 막대 차트 + 종목 태그
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(
                    left: BorderSide(color: borderColor, width: 0.9),
                    right: BorderSide(color: borderColor, width: 0.9),
                    bottom: BorderSide(color: borderColor, width: 0.9),
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
                child: Column(
                  children: [
                    SizedBox(
                      height: 68,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(barHeights.length, (i) {
                          final isPeak = i == 2 || i == 5;
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 24,
                                height: barHeights[i],
                                decoration: BoxDecoration(
                                  gradient: isPeak
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFF176B5B),
                                            Color(0xFF28A389),
                                          ],
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                        )
                                      : null,
                                  color: isPeak
                                      ? null
                                      : (isDark
                                          ? const Color(0xFF2E3F3B)
                                          : const Color(0xFFD5EBE5)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                barMonths[i],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isPeak
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isPeak
                                      ? (isDark
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFF176B5B))
                                      : mutedText,
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildMiniTag('SCHD', isDark),
                        const SizedBox(width: 6),
                        _buildMiniTag('리얼티인컴', isDark),
                        const SizedBox(width: 6),
                        _buildMiniTag('삼성전자', isDark),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniTag(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF292929) : const Color(0xFFF5F2EC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.grey[300] : const Color(0xFF5D564D),
        ),
      ),
    );
  }
}

class _CompoundMockVisual extends StatelessWidget {
  const _CompoundMockVisual();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final emeraldAccent = isDark ? const Color(0xFF34D399) : primaryColor;

    return Container(
      width: 276,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 15),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F1F1F) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: isDark ? const Color(0xFF303030) : const Color(0xFFE7E2D8),
          width: 0.9,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '15년 후 예상 자산',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.grey[400] : const Color(0xFF6B645A),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_graph_rounded,
                        size: 12, color: emeraldAccent),
                    const SizedBox(width: 3),
                    Text(
                      '연 8.5% 복리',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: emeraldAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '₩5억 4,800만',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : const Color(0xFF1C1B19),
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 62,
            width: double.infinity,
            child: CustomPaint(
              painter: _MiniCompoundChartPainter(
                color: emeraldAccent,
                isDark: isDark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF282828) : const Color(0xFFF6F4EF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: BoxDecoration(
                        color: emeraldAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '월 적립 + 배당 전액 재투자',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark ? Colors.grey[300] : const Color(0xFF5D564D),
                      ),
                    ),
                  ],
                ),
                Text(
                  '목표 100%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: emeraldAccent,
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

class _MiniCompoundChartPainter extends CustomPainter {
  final Color color;
  final bool isDark;

  const _MiniCompoundChartPainter({required this.color, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0.28),
          color.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height * 0.88);
    path.cubicTo(
      size.width * 0.35,
      size.height * 0.82,
      size.width * 0.65,
      size.height * 0.44,
      size.width,
      size.height * 0.08,
    );

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    final dotCenter = Offset(size.width, size.height * 0.08);
    canvas.drawCircle(
      dotCenter,
      7,
      Paint()..color = color.withValues(alpha: 0.28),
    );
    canvas.drawCircle(dotCenter, 4.2, Paint()..color = color);
    canvas.drawCircle(dotCenter, 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PrivacyMockVisual extends StatelessWidget {
  const _PrivacyMockVisual();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1F1F1F) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF303030) : const Color(0xFFE7E2D8);
    final emeraldAccent =
        isDark ? const Color(0xFF34D399) : const Color(0xFF176B5B);

    const highlights = [
      (icon: Icons.lock_outline_rounded, text: '마이데이터·회원가입 없이 100% 기기 저장'),
      (icon: Icons.groups_rounded, text: '가족·목적별 다중 프로필 및 전체 합산'),
      (icon: Icons.savings_outlined, text: 'ISA·연금저축·IRP 절세 환급 분석'),
    ];

    return Container(
      width: 276,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF104D42), Color(0xFF1E7B69)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF176B5B).withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '프라이빗 자산 보안',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: isDark ? Colors.white : const Color(0xFF1C1B19),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '서버 전송 0% · 평생 완전 무료',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: emeraldAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ...highlights.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF282828) : const Color(0xFFF7F5F0),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Icon(item.icon, size: 15, color: emeraldAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color:
                            isDark ? Colors.grey[200] : const Color(0xFF3A352E),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── 메인 탭 네비게이션 ───────────────────────────────────

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({
    super.key,
    required this.storage,
    this.startInDemoMode = false,
  });

  final StorageService storage;
  final bool startInDemoMode;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late List<Holding> _holdings;
  late SimulationSettings _settings;
  late List<AssetHistorySnapshot> _assetHistory;
  bool _isSyncing = false;
  bool _pendingResync = false;
  bool _isAppResumed = true;
  bool _isDemoMode = false;
  Timer? _periodicSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    themeNotifier.addListener(_updateWidget);
    final savedHoldings = widget.storage.loadHoldings();
    if (widget.startInDemoMode && savedHoldings.isEmpty) {
      final activeProfile = widget.storage.profiles.firstWhere(
        (p) => p.id == widget.storage.activeProfileId,
        orElse: () => widget.storage.profiles.first,
      );
      final bundle = SamplePortfolioGenerator.create(
        exchangeRate: widget.storage.lastExchangeRate,
        ownerProfileId: activeProfile.id,
        ownerProfileName: activeProfile.name,
      );
      _isDemoMode = true;
      _holdings = bundle.holdings;
      _assetHistory = bundle.history;
      _settings = bundle.settings;
    } else {
      _holdings = savedHoldings;
      _settings = widget.storage.loadSettings();
      _assetHistory = widget.storage.loadAssetHistory();
      _updateWidget();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndSyncPrices();
    });
    _periodicSyncTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted && _isAppResumed) {
        _checkAndSyncPrices();
      }
    });
  }

  @override
  void dispose() {
    _periodicSyncTimer?.cancel();
    themeNotifier.removeListener(_updateWidget);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    _updateWidget();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
    if (_isAppResumed) {
      _checkAndSyncPrices();
    }
  }

  void _loadDataForProfile() {
    setState(() {
      _isDemoMode = false;
      _holdings = widget.storage.loadHoldings();
      _settings = widget.storage.loadSettings();
      _assetHistory = widget.storage.loadAssetHistory();
    });
    _updateWidget();
    _checkAndSyncPrices();
  }

  void _enterDemoMode() {
    HapticFeedback.mediumImpact();
    final activeProfile = widget.storage.profiles.firstWhere(
      (p) => p.id == widget.storage.activeProfileId,
      orElse: () => widget.storage.profiles.first,
    );
    final bundle = SamplePortfolioGenerator.create(
      exchangeRate: widget.storage.lastExchangeRate,
      ownerProfileId: activeProfile.id,
      ownerProfileName: activeProfile.name,
    );
    setState(() {
      _isDemoMode = true;
      _holdings = bundle.holdings;
      _assetHistory = bundle.history;
      _settings = bundle.settings;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('샘플 포트폴리오 체험을 시작했습니다. 배당·시뮬레이션·절세 탭도 둘러보세요!'),
          backgroundColor: Color(0xFF176B5B),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _exitDemoMode({bool openAddSheet = false}) {
    HapticFeedback.lightImpact();
    _loadDataForProfile();
    if (openAddSheet && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openAddHoldingSheet();
        }
      });
    }
  }

  void _switchProfile(String profileId) {
    widget.storage.activeProfileId = profileId;
    _loadDataForProfile();
  }

  void _openProfileSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) {
        return ProfileSelectionSheet(
          storage: widget.storage,
          onProfileSelected: (profileId) {
            Navigator.pop(context);
            _switchProfile(profileId);
          },
          onProfileAdded: () {
            Navigator.pop(context);
            _openAddProfileDialog();
          },
          onProfileEdited: () {
            _loadDataForProfile();
          },
        );
      },
    );
  }

  void _openAddProfileDialog() async {
    final newId = await showDialog<String>(
      context: context,
      builder: (context) => AddProfileDialog(storage: widget.storage),
    );
    if (newId != null) {
      _switchProfile(newId);
    }
  }

  Future<void> _checkAndSyncPrices() async {
    if (_isDemoMode) return;
    final lastSyncedAt = widget.storage.lastSyncedAt;
    if (lastSyncedAt == null || DateTime.now().difference(lastSyncedAt).inMinutes >= 5) {
      if (refreshIndicatorKey.currentState != null) {
        refreshIndicatorKey.currentState?.show();
      } else {
        await _syncPrices();
      }
    }
  }

  Future<void> _syncPrices() async {
    if (_isDemoMode) return;
    if (_isSyncing) {
      _pendingResync = true;
      return;
    }
    final syncProfileId = widget.storage.activeProfileId;
    setState(() => _isSyncing = true);

    try {
      final yahooService = YahooFinanceService();

      // Always fetch the latest USD-KRW exchange rate first on sync
      bool usdRateUpdated = false;
      final Map<String, double?> liveExchangeRates = {};
      try {
        final double? usdRate = await yahooService.fetchExchangeRate('USD');
        liveExchangeRates['USD'] = usdRate;
        if (usdRate != null && widget.storage.activeProfileId == syncProfileId) {
          widget.storage.lastExchangeRate = usdRate;
          usdRateUpdated = true;
        }
      } catch (e) {
        debugPrint("Failed to fetch USD exchange rate: $e");
      }

      // 동기화 시작 시점의 고유 심볼 목록 추출 (중간에 자산 추가/수정/삭제 시 인덱스 밀림 방지)
      final symbolsToSync = _holdings
          .where((h) =>
              h.symbol != null &&
              h.symbol!.isNotEmpty &&
              (h.type == AssetType.usStock ||
                  h.type == AssetType.koreanStock ||
                  h.type == AssetType.etf))
          .map((h) => h.symbol!)
          .toSet();

      final Map<String, ({double price, double rawPrice, String currency, List<Map<String, dynamic>>? dividends, bool hasLivePrice})> syncedQuotes = {};

      for (final symbol in symbolsToSync) {
        if (!mounted || widget.storage.activeProfileId != syncProfileId) return;

        final details = await yahooService.fetchStockDetails(symbol);
        if (details != null && details['price'] != null) {
          final rawPrice = (details['price'] as num).toDouble();
          final currency = (details['currency'] as String?)?.toUpperCase() ?? 'USD';

          double price = rawPrice;
          bool hasLivePrice = true;
          if (currency != 'KRW') {
            double? liveRate;
            if (liveExchangeRates.containsKey(currency)) {
              liveRate = liveExchangeRates[currency];
            } else {
              liveRate = await yahooService.fetchExchangeRate(currency);
              liveExchangeRates[currency] = liveRate;
            }
            double? exchangeRate = liveRate;
            if (exchangeRate != null) {
              if (currency == 'USD' && widget.storage.activeProfileId == syncProfileId) {
                widget.storage.lastExchangeRate = exchangeRate;
                usdRateUpdated = true;
              }
            } else {
              hasLivePrice = false;
              // 환율 조회 실패 시 고정 환율로 덮어쓰지 않고 기존 보유 종목의 적용 환율 또는 마지막 저장 환율 유지
              final existingWithRate = _holdings
                  .where((h) =>
                      h.symbol == symbol &&
                      h.originalPrice != null &&
                      h.originalPrice! > 0 &&
                      h.price > 0)
                  .firstOrNull;
              if (existingWithRate != null) {
                exchangeRate = existingWithRate.price / existingWithRate.originalPrice!;
              } else if (currency == 'USD') {
                exchangeRate = widget.storage.lastExchangeRate;
              }
            }
            if (exchangeRate == null || exchangeRate <= 0) continue;
            price = rawPrice * exchangeRate;
          }

          final fetchedDividends = details['dividends'] as List<Map<String, dynamic>>?;
          syncedQuotes[symbol] = (
            price: price,
            rawPrice: rawPrice,
            currency: currency,
            dividends: fetchedDividends,
            hasLivePrice: hasLivePrice,
          );
        }
      }

      if (!mounted || widget.storage.activeProfileId != syncProfileId) return;

      bool hasUpdates = false;
      for (final holding in _holdings) {
        final symbol = holding.symbol;
        if (symbol == null || !syncedQuotes.containsKey(symbol)) continue;

        final quote = syncedQuotes[symbol]!;
        List<Map<String, dynamic>>? newDividends = quote.dividends;

        // API 오류나 일시적 통신 지연으로 빈 배열 반환 시 기존 배당 내역 유지
        if ((newDividends == null || newDividends.isEmpty) &&
            holding.dividends != null &&
            holding.dividends!.isNotEmpty) {
          newDividends = holding.dividends;
        }

        bool dividendsChanged = false;
        if (holding.dividends?.length != newDividends?.length) {
          dividendsChanged = true;
        } else if (holding.dividends != null && newDividends != null) {
          for (int j = 0; j < holding.dividends!.length; j++) {
            if (holding.dividends![j]['date'] != newDividends[j]['date'] ||
                holding.dividends![j]['amount'] != newDividends[j]['amount']) {
              dividendsChanged = true;
              break;
            }
          }
        }

        if (holding.price != quote.price ||
            holding.originalPrice != quote.rawPrice ||
            holding.currency != quote.currency ||
            dividendsChanged) {
          holding.price = quote.price;
          holding.originalPrice = quote.rawPrice;
          holding.currency = quote.currency;
          if (dividendsChanged) {
            holding.dividends = newDividends;
          }
          hasUpdates = true;
        }
      }

      if (hasUpdates && mounted) {
        setState(() {
          _holdings = List.from(_holdings);
        });
        _saveAll();
      }

      final bool syncSucceeded = symbolsToSync.isEmpty
          ? usdRateUpdated
          : syncedQuotes.isNotEmpty;
      final currentSymbols = _holdings
          .where((h) =>
              h.symbol != null &&
              h.symbol!.isNotEmpty &&
              (h.type == AssetType.usStock ||
                  h.type == AssetType.koreanStock ||
                  h.type == AssetType.etf))
          .map((h) => h.symbol!)
          .toSet();
      final bool allQuotesSynced = currentSymbols.isEmpty
          ? usdRateUpdated
          : currentSymbols.every(
              (s) => syncedQuotes.containsKey(s) && syncedQuotes[s]!.hasLivePrice,
            );

      if (syncSucceeded && mounted && widget.storage.activeProfileId == syncProfileId) {
        widget.storage.lastSyncedAt = DateTime.now();
        bool historyRecorded = false;
        if (allQuotesSynced && _holdings.isNotEmpty) {
          widget.storage.recordDailyAssetSnapshot(
            holdings: _holdings,
            date: DateTime.now(),
            profileId: syncProfileId,
          );
          _assetHistory = widget.storage.loadAssetHistory(profileId: syncProfileId);
          historyRecorded = true;
        }
        if (!hasUpdates || historyRecorded) {
          setState(() {});
        }
      }
      portfolioNewsKey.currentState?.fetchNews();
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      } else {
        _isSyncing = false;
      }
      if (_pendingResync && mounted) {
        _pendingResync = false;
        _syncPrices();
      }
    }
  }

  void _saveAll() {
    if (_isDemoMode) return;
    widget.storage.saveHoldings(_holdings);
    widget.storage.saveSettings(_settings);
    _updateWidget();
  }

  void _updateWidget() {
    final formattedTotal = formatCurrencyFull(_currentValue);
    double target = _settings.targetAmount;
    double percent = target > 0 ? (_currentValue / target * 100).clamp(0.0, 100.0) : 0.0;
    String percentStr = "은퇴 달성률 " + percent.toStringAsFixed(1) + "%";
    
    final currentMode = themeNotifier.value;
    final bool isDark = currentMode == ThemeMode.dark ||
        (currentMode == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);

    HomeWidget.saveWidgetData<String>('total_wealth', formattedTotal);
    HomeWidget.saveWidgetData<String>('progress_percent', percentStr);
    HomeWidget.saveWidgetData<bool>('is_dark_mode', isDark);
    HomeWidget.updateWidget(
      androidName: 'WealthWidgetProvider',
      iOSName: 'WealthWidget',
    );
    HomeWidget.updateWidget(
      androidName: 'WealthWidgetMiniProvider',
    );
  }

  double get _currentValue =>
      _holdings.fold(0, (previous, holding) => previous + holding.value);

  double get _actualDividendYield {
    if (_holdings.isEmpty || _currentValue <= 0) return 0.0;
    final divData = calculateDividendData(
      holdings: _holdings,
      lastExchangeRate: widget.storage.lastExchangeRate,
      applyTax: false,
    );
    // 현금 자산을 포함한 전체 포트폴리오 평가액(_currentValue) 대비 실효 배당수익률 산출
    return (divData.annualTotal / _currentValue) * 100;
  }

  double get _effectiveDividendYield {
    if (_settings.dividendYield <= 0) return 0.0;
    if (_holdings.isNotEmpty) {
      return _actualDividendYield;
    }
    return _settings.dividendYield;
  }

  List<ProjectionPoint> _buildProjection(double dividendYieldPercent) =>
      calculateProjectionPoints(
        initialAsset: _currentValue,
        monthlyContribution: _settings.monthlyContribution,
        annualReturnPercent: _settings.annualReturn,
        dividendYieldPercent: dividendYieldPercent,
        contributionGrowthPercent: _settings.contributionGrowth,
        years: _settings.years,
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final effectiveDividendYield = _effectiveDividendYield;
    final projectionPoints = _buildProjection(effectiveDividendYield);
    final projectedValue = projectionPoints.isEmpty ? 0.0 : projectionPoints.last.total;
    final gain = projectedValue - _currentValue;

    return Scaffold(
      body: Column(
        children: [
          if (_isDemoMode) _buildDemoModeBanner(isDark),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: _isDemoMode,
              child: Stack(
                children: [
                  IndexedStack(
                    index: _currentIndex,
                    children: [
                      AssetManagementTab(
                        storage: widget.storage,
                        holdings: _holdings,
                        assetHistory: _assetHistory,
                        currentValue: _currentValue,
                        lastSyncedAt: widget.storage.lastSyncedAt,
                        lastExchangeRate: widget.storage.lastExchangeRate,
                        isSyncing: _isSyncing,
                        showForeignInKrw: widget.storage.displayUsd,
                        onToggleForeignInKrw: (val) => setState(() {
                          widget.storage.displayUsd = val;
                        }),
                        onAdd: _openAddHoldingSheet,
                        onEdit: _openEditHoldingSheet,
                        onAdjustQuantity: _openQuantityAdjustment,
                        onDelete: _confirmDelete,
                        onRefresh: _syncPrices,
                        onPremiumChanged: () => setState(() {}),
                        onProfileTap: _openProfileSelectionSheet,
                        onTrySample: _enterDemoMode,
                        onDataRestored: _loadDataForProfile,
                      ),
                      DividendTab(
                        storage: widget.storage,
                        holdings: _holdings,
                        onPremiumChanged: () => setState(() {}),
                        onDataRestored: _loadDataForProfile,
                        isActive: _currentIndex == 1,
                      ),
                      SimulationTab(
                        storage: widget.storage,
                        holdings: _holdings,
                        currentValue: _currentValue,
                        projectedValue: projectedValue,
                        years: _settings.years,
                        gain: gain,
                        annualReturn: _settings.annualReturn,
                        dividendYield: effectiveDividendYield,
                        monthlyContribution: _settings.monthlyContribution,
                        contributionGrowth: _settings.contributionGrowth,
                        projectionPoints: projectionPoints,
                        targetAmount: _settings.targetAmount,
                        targetYears: _settings.targetYears,
                        onAnnualReturnChanged: (v) => setState(() {
                          _settings.annualReturn = v;
                          _saveAll();
                        }),
                        onDividendYieldChanged: (v) => setState(() {
                          _settings.dividendYield = v;
                          _saveAll();
                        }),
                        onMonthlyContributionChanged: (v) => setState(() {
                          _settings.monthlyContribution = v;
                          _saveAll();
                        }),
                        onContributionGrowthChanged: (v) => setState(() {
                          _settings.contributionGrowth = v;
                          _saveAll();
                        }),
                        onYearsChanged: (v) => setState(() {
                          _settings.years = v;
                          _saveAll();
                        }),
                        onTargetAmountChanged: (v) => setState(() {
                          _settings.targetAmount = v;
                          _saveAll();
                        }),
                        onTargetYearsChanged: (v) => setState(() {
                          _settings.targetYears = v;
                          _saveAll();
                        }),
                        onDataRestored: _loadDataForProfile,
                      ),
                      PensionTaxTab(
                        holdings: _holdings,
                        storage: widget.storage,
                        isDemoMode: _isDemoMode,
                        onDataRestored: _loadDataForProfile,
                      ),
                    ],
                  ),
                  if (_isSyncing)
                    Positioned(
                      top: _isDemoMode ? 0 : MediaQuery.of(context).padding.top,
                      left: 0,
                      right: 0,
                      child: const LinearProgressIndicator(
                        minHeight: 3,
                        color: Color(0xFF176B5B),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(

        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161616) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF262626) : const Color(0xFFE8E4DC),
              width: 0.8,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AdBannerWidget(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      label: '내 자산',
                      icon: Icons.account_balance_wallet_outlined,
                      activeIcon: Icons.account_balance_wallet_rounded,
                      isDark: isDark,
                      primaryColor: primaryColor,
                    ),
                    _buildNavItem(
                      index: 1,
                      label: '배당',
                      icon: Icons.calendar_month_outlined,
                      activeIcon: Icons.calendar_month_rounded,
                      isDark: isDark,
                      primaryColor: primaryColor,
                    ),
                    _buildNavItem(
                      index: 2,
                      label: '시뮬레이션',
                      icon: Icons.auto_graph_outlined,
                      activeIcon: Icons.auto_graph_rounded,
                      isDark: isDark,
                      primaryColor: primaryColor,
                    ),
                    _buildNavItem(
                      index: 3,
                      label: '연금/절세',
                      icon: Icons.savings_outlined,
                      activeIcon: Icons.savings_rounded,
                      isDark: isDark,
                      primaryColor: primaryColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDemoModeBanner(bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0E3930), Color(0xFF165447)]
              : const [Color(0xFF104D42), Color(0xFF196E5E)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 13.5,
                  color: Color(0xFF86EFAC),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '샘플 포트폴리오 체험 중',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => _exitDemoMode(openAddSheet: true),
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
                    child: Text(
                      '내 자산 입력',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF104D42),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => _exitDemoMode(),
                icon: const Icon(Icons.close_rounded, size: 18),
                color: Colors.white.withValues(alpha: 0.85),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                tooltip: '체험 종료',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required bool isDark,
    required Color primaryColor,
  }) {
    final isSelected = _currentIndex == index;
    final activeColor = isDark ? const Color(0xFF34D399) : primaryColor;
    final inactiveColor = isDark ? const Color(0xFF757575) : const Color(0xFF8F887D);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_currentIndex != index) {
            HapticFeedback.selectionClick();
            setState(() => _currentIndex = index);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? const Color(0xFF1E3A33) : const Color(0xFFE8F5F1))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? activeColor : inactiveColor,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Future<void> _showPremiumLimitDialog(String content) async {
    final upgrade = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark 
            ? const Color(0xFF1E1E1E) 
            : const Color(0xFFF9F8F6),
        title: const Row(
          children: [
            Icon(Icons.lock_outline, color: Color(0xFFEAA622)),
            SizedBox(width: 8),
            Text('👑 프리미엄 제한', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          content,
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              '나중에',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.white54 
                    : Colors.black54
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF176B5B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('프리미엄 혜택 보기'),
          ),
        ],
      ),
    );

    if (upgrade == true && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PremiumSubscriptionScreen(storage: widget.storage),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<Profile?> _pickTargetProfileForAdd() async {
    final profiles = widget.storage.profiles;
    if (!widget.storage.isAllProfilesMode || profiles.length <= 1) {
      return profiles.firstWhere(
        (p) => p.id == widget.storage.activeProfileId,
        orElse: () => profiles.first,
      );
    }

    return showModalBottomSheet<Profile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (_) => TargetProfilePickerSheet(storage: widget.storage),
    );
  }

  Future<void> _openAddHoldingSheet() async {
    final targetProfile = await _pickTargetProfileForAdd();
    if (targetProfile == null || !mounted) return;

    final holding = await showModalBottomSheet<Holding>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) => HoldingFormSheet(
        lastExchangeRate: widget.storage.lastExchangeRate,
      ),
    );

    if (holding != null && mounted) {
      if (_isDemoMode) {
        _isDemoMode = false;
        _holdings = widget.storage.loadHoldings();
        _settings = widget.storage.loadSettings();
        _assetHistory = widget.storage.loadAssetHistory();
      }
      holding.ownerProfileId = targetProfile.id;
      holding.ownerProfileName = targetProfile.name;

      if (holding.currency == 'USD' &&
          holding.originalPrice != null &&
          holding.originalPrice! > 0 &&
          holding.price > 0) {
        widget.storage.lastExchangeRate = holding.price / holding.originalPrice!;
      }

      final fallbackOwnerId = widget.storage.profiles.first.id;
      final existingIndex = _holdings.indexWhere((h) =>
          (h.ownerProfileId ?? fallbackOwnerId) == targetProfile.id &&
          h.account == holding.account &&
          ((holding.symbol?.isNotEmpty == true && h.symbol == holding.symbol) ||
          ((holding.symbol?.isEmpty ?? true) && h.name == holding.name && h.type == holding.type)));

      String message;
      final prefix = widget.storage.isAllProfilesMode
          ? "[${targetProfile.name}] "
          : "";
      if (existingIndex != -1) {
        final existing = _holdings[existingIndex];
        final totalQuantity = existing.quantity + holding.quantity;

        // 최신 시장 시세(price / originalPrice)는 최신 단가로 유지하고 수량만 합산
        final latestPrice = holding.price > 0 ? holding.price : existing.price;
        final latestOriginalPrice = holding.originalPrice ?? existing.originalPrice;

        // 배당 데이터 보존: 새로 추가된 배당 데이터가 유효할 때만 갱신, 아니면 기존 데이터 유지
        final effectiveDividends = (holding.dividends != null && holding.dividends!.isNotEmpty)
            ? holding.dividends
            : existing.dividends;

        final updated = Holding(
          name: existing.name,
          symbol: existing.symbol,
          type: existing.type,
          account: existing.account,
          quantity: totalQuantity,
          price: latestPrice,
          originalPrice: latestOriginalPrice,
          currency: holding.currency ?? existing.currency,
          dividends: effectiveDividends,
          ownerProfileId: targetProfile.id,
          ownerProfileName: targetProfile.name,
        );

        setState(() => _holdings = List.from(_holdings)..[existingIndex] = updated);
        message = "$prefix'${holding.name}' 자산이 기존 수량에 합산되었습니다.";
      } else {
        setState(() => _holdings = List.from(_holdings)..add(holding));
        message = "$prefix'${holding.name}' 자산이 추가되었습니다.";
      }

      _saveAll();
      _syncPrices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFF176B5B),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        // 바텀시트가 닫힌 직후 자연스러운 작업 완료 시점에 전면광고 노출 (3분 쿨다운 적용)
        Future.delayed(const Duration(milliseconds: 300), () {
          AdService.showInterstitialAd();
        });
      }
    }
  }

  void _openQuantityAdjustment(Holding holding, double delta) {
    if (holding.type == AssetType.cash) return;
    final index = _holdings.indexOf(holding);
    if (index < 0) return;

    final effectiveDelta = (delta < 0 && holding.quantity + delta < 0)
        ? -holding.quantity
        : delta;
    if (effectiveDelta == 0) return;

    HapticFeedback.lightImpact();
    final updated = applyQuantityChange(holding, effectiveDelta);
    setState(() => _holdings = List<Holding>.from(_holdings)..[index] = updated);
    _saveAll();
  }

  Future<void> _openEditHoldingSheet(Holding originalHolding) async {
    final index = _holdings.indexOf(originalHolding);
    if (index == -1) return;

    final holding = await showModalBottomSheet<Holding>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (context) => HoldingFormSheet(
        initialHolding: originalHolding,
        lastExchangeRate: widget.storage.lastExchangeRate,
      ),
    );

    if (holding != null && mounted) {
      final fallbackOwnerId = widget.storage.profiles.first.id;
      final ownerId = originalHolding.ownerProfileId ?? fallbackOwnerId;
      final ownerName = originalHolding.ownerProfileName;
      holding.ownerProfileId = ownerId;
      holding.ownerProfileName = ownerName;

      if (holding.currency == 'USD' &&
          holding.originalPrice != null &&
          holding.originalPrice! > 0 &&
          holding.price > 0) {
        widget.storage.lastExchangeRate = holding.price / holding.originalPrice!;
      }

      final duplicateIndex = _holdings.indexWhere((h) =>
          !identical(h, originalHolding) &&
          (h.ownerProfileId ?? fallbackOwnerId) == ownerId &&
          h.account == holding.account &&
          ((holding.symbol?.isNotEmpty == true && h.symbol == holding.symbol) ||
              ((holding.symbol?.isEmpty ?? true) &&
                  h.name == holding.name &&
                  h.type == holding.type)));

      String message;
      if (duplicateIndex != -1) {
        final existing = _holdings[duplicateIndex];
        final totalQuantity = existing.quantity + holding.quantity;
        final latestPrice = holding.price > 0 ? holding.price : existing.price;
        final latestOriginalPrice = holding.originalPrice ?? existing.originalPrice;
        final effectiveDividends =
            (holding.dividends != null && holding.dividends!.isNotEmpty)
                ? holding.dividends
                : existing.dividends;

        final merged = Holding(
          name: existing.name,
          symbol: existing.symbol,
          type: existing.type,
          account: existing.account,
          quantity: totalQuantity,
          price: latestPrice,
          originalPrice: latestOriginalPrice,
          currency: holding.currency ?? existing.currency,
          dividends: effectiveDividends,
          ownerProfileId: ownerId,
          ownerProfileName: ownerName,
        );

        final nextList = List<Holding>.from(_holdings);
        nextList[duplicateIndex] = merged;
        nextList.removeWhere((h) => identical(h, originalHolding));
        setState(() => _holdings = nextList);
        message = "'${holding.name}' 자산이 동일 계좌 기존 수량에 합산되었습니다.";
      } else {
        final currentIndex = _holdings.indexOf(originalHolding);
        final targetIndex = currentIndex != -1
            ? currentIndex
            : (index < _holdings.length ? index : -1);
        if (targetIndex == -1) return;

        setState(() => _holdings = List.from(_holdings)..[targetIndex] = holding);
        message = "'${holding.name}' 자산이 수정되었습니다.";
      }

      _saveAll();
      _syncPrices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFF176B5B),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        // 바텀시트가 닫힌 직후 자연스러운 작업 완료 시점에 전면광고 노출 (체험 모드 제외, 3분 쿨다운 적용)
        if (!_isDemoMode) {
          Future.delayed(const Duration(milliseconds: 300), () {
            AdService.showInterstitialAd();
          });
        }
      }
    }
  }

  void _confirmDelete(Holding holding) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final mediaQuery = MediaQuery.of(ctx);
        final systemBottomPadding =
            math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
        final surfaceBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;
        final cardBg =
            isDark ? const Color(0xFF242424) : const Color(0xFFF8F6F1);
        final borderColor =
            isDark ? const Color(0xFF333333) : const Color(0xFFE7E2D8);
        final mutedText =
            isDark ? Colors.grey[400]! : const Color(0xFF7A7265);
        final dangerColor =
            isDark ? const Color(0xFFE06666) : const Color(0xFFC94444);

        return Container(
          decoration: BoxDecoration(
            color: surfaceBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              systemBottomPadding > 0 ? (systemBottomPadding + 24.0) : 24.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 상단 드래그 핸들 ──
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey[700]
                          : const Color(0xFFDDD8CE),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // ── 헤더 ──
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: dangerColor.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: dangerColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '자산 삭제',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '선택하신 자산을 보유 목록에서 삭제할까요?',
                            style: TextStyle(
                              fontSize: 12,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                      iconSize: 20,
                      color: mutedText,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 대상 자산 요약 카드 ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 15, vertical: 14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    holding.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF1A1A1A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF176B5B)
                                        .withValues(alpha: isDark ? 0.2 : 0.1),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    holding.account.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFF176B5B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              holding.type == AssetType.cash
                                  ? '현금 자산'
                                  : '${formatQuantity(holding.quantity)}주 · ${holding.formatOriginalPrice()}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        formatCurrencyFull(holding.value),
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1A1A1A),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── 안내 문구 ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1.5),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 13.5,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '현재 보유 목록에서만 삭제되며 복구할 수 없습니다. 과거 월별 자산 기록은 그대로 유지됩니다.',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── 취소 / 삭제 액션 버튼 ──
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: TextButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF2EEE6),
                            foregroundColor: isDark
                                ? Colors.grey[200]
                                : const Color(0xFF4A443D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            '취소',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            final next = List<Holding>.from(_holdings)
                              ..remove(holding);
                            if (_isDemoMode && next.isEmpty) {
                              _exitDemoMode();
                              return;
                            }
                            setState(() => _holdings = next);
                            _saveAll();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text("'${holding.name}' 자산이 삭제되었습니다."),
                                backgroundColor: const Color(0xFF2B2620),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: dangerColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            '삭제하기',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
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
        );
      },
    );
  }
}

// ─── 자산 관리 탭 ─────────────────────────────────────────

