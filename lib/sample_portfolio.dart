import 'asset_history.dart';
import 'models.dart';
import 'yahoo_finance_service.dart';

/// 인기 종목 빠른 선택 카테고리
enum PopularStockCategory {
  korean('국내 주식'),
  us('미국 주식'),
  etf('인기 ETF');

  const PopularStockCategory(this.label);
  final String label;
}

/// 자산 추가 시트에서 원탭으로 바로 선택할 수 있는 인기 종목 프리셋
class PopularStockPreset {
  const PopularStockPreset({
    required this.label,
    required this.symbol,
    required this.shortname,
    required this.exchange,
    required this.quoteType,
    required this.category,
  });

  final String label;
  final String symbol;
  final String shortname;
  final String exchange;
  final String quoteType;
  final PopularStockCategory category;

  YahooFinanceSearchResult toSearchResult() => YahooFinanceSearchResult(
        symbol: symbol,
        shortname: shortname,
        exchange: exchange,
        quoteType: quoteType,
      );
}

/// 한국 투자자들이 가장 많이 매수하는 대표 인기 종목 30선 (국내 10 · 미국 10 · ETF 10)
const List<PopularStockPreset> kPopularStockPresets = [
  // ── 국내 주식 TOP 10 ──
  PopularStockPreset(
    label: '삼성전자',
    symbol: '005930.KS',
    shortname: '삼성전자',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: '삼성전자우',
    symbol: '005935.KS',
    shortname: '삼성전자우',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: 'SK하이닉스',
    symbol: '000660.KS',
    shortname: 'SK하이닉스',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: '현대차',
    symbol: '005380.KS',
    shortname: '현대차',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: '기아',
    symbol: '000270.KS',
    shortname: '기아',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: 'NAVER',
    symbol: '035420.KS',
    shortname: 'NAVER',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: '카카오',
    symbol: '035720.KS',
    shortname: '카카오',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: 'KB금융',
    symbol: '105560.KS',
    shortname: 'KB금융',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: '신한지주',
    symbol: '055550.KS',
    shortname: '신한지주',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),
  PopularStockPreset(
    label: 'KT&G',
    symbol: '033780.KS',
    shortname: 'KT&G',
    exchange: 'KOSPI',
    quoteType: 'EQUITY',
    category: PopularStockCategory.korean,
  ),

  // ── 미국 주식 TOP 10 ──
  PopularStockPreset(
    label: '애플',
    symbol: 'AAPL',
    shortname: 'Apple Inc.',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '엔비디아',
    symbol: 'NVDA',
    shortname: 'NVIDIA Corporation',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '테슬라',
    symbol: 'TSLA',
    shortname: 'Tesla, Inc.',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '마이크로소프트',
    symbol: 'MSFT',
    shortname: 'Microsoft Corporation',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '구글(알파벳)',
    symbol: 'GOOGL',
    shortname: 'Alphabet Inc.',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '아마존',
    symbol: 'AMZN',
    shortname: 'Amazon.com, Inc.',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '리얼티인컴',
    symbol: 'O',
    shortname: 'Realty Income Corporation',
    exchange: 'NYSE',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '코카콜라',
    symbol: 'KO',
    shortname: 'The Coca-Cola Company',
    exchange: 'NYSE',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '브로드컴',
    symbol: 'AVGO',
    shortname: 'Broadcom Inc.',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),
  PopularStockPreset(
    label: '스타벅스',
    symbol: 'SBUX',
    shortname: 'Starbucks Corporation',
    exchange: 'NASDAQ',
    quoteType: 'EQUITY',
    category: PopularStockCategory.us,
  ),

  // ── 국내·미국 인기 ETF TOP 10 ──
  PopularStockPreset(
    label: 'SCHD',
    symbol: 'SCHD',
    shortname: 'Schwab US Dividend Equity ETF',
    exchange: 'NYSE ARCA',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'QQQ',
    symbol: 'QQQ',
    shortname: 'Invesco QQQ Trust',
    exchange: 'NASDAQ',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'VOO',
    symbol: 'VOO',
    shortname: 'Vanguard S&P 500 ETF',
    exchange: 'NYSE ARCA',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'JEPI',
    symbol: 'JEPI',
    shortname: 'JPMorgan Equity Premium Income ETF',
    exchange: 'NYSE ARCA',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'JEPQ',
    symbol: 'JEPQ',
    shortname: 'JPMorgan Nasdaq Equity Premium Income ETF',
    exchange: 'NASDAQ',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'SPY',
    symbol: 'SPY',
    shortname: 'SPDR S&P 500 ETF Trust',
    exchange: 'NYSE ARCA',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'TIGER 미국배당',
    symbol: '458730.KS',
    shortname: 'TIGER 미국배당다우존스',
    exchange: 'KOSPI',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'TIGER S&P500',
    symbol: '360750.KS',
    shortname: 'TIGER 미국S&P500',
    exchange: 'KOSPI',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'KODEX S&P500',
    symbol: '379800.KS',
    shortname: 'KODEX 미국S&P500',
    exchange: 'KOSPI',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
  PopularStockPreset(
    label: 'SOL 미국배당',
    symbol: '446720.KS',
    shortname: 'SOL 미국배당다우존스',
    exchange: 'KOSPI',
    quoteType: 'ETF',
    category: PopularStockCategory.etf,
  ),
];

List<PopularStockPreset> popularPresetsFor(PopularStockCategory category) =>
    kPopularStockPresets.where((p) => p.category == category).toList();

/// 신규 유저 10초 미리보기용 체험 포트폴리오 번들 (인메모리 전용, Hive에 저장되지 않음)
class SamplePortfolioBundle {
  const SamplePortfolioBundle({
    required this.holdings,
    required this.history,
    required this.settings,
  });

  final List<Holding> holdings;
  final List<AssetHistorySnapshot> history;
  final SimulationSettings settings;
}

class SamplePortfolioGenerator {
  SamplePortfolioGenerator._();

  static int _unixSeconds(int year, int month, int day) {
    final maxDay = DateTime(year, month + 1, 0).day;
    final safeDay = day > maxDay ? maxDay : day;
    return DateTime(year, month, safeDay, 9, 0).millisecondsSinceEpoch ~/ 1000;
  }

  /// 기준일(today) 직전 12개월에 해당하는 월배당 이력 생성
  static List<Map<String, dynamic>> _monthlyDividends({
    required DateTime today,
    required int exDay,
    required double amount,
  }) {
    final List<Map<String, dynamic>> list = [];
    for (int offset = 12; offset >= 1; offset--) {
      final target = DateTime(today.year, today.month - offset, 1);
      final ts = _unixSeconds(target.year, target.month, exDay);
      final dt = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
      if (!dt.isAfter(today)) {
        list.add({'date': ts, 'amount': amount});
      }
    }
    return list;
  }

  /// 기준일(today) 직전 12개월에 해당하는 분기배당 이력 생성
  static List<Map<String, dynamic>> _quarterlyDividends({
    required DateTime today,
    required List<int> exMonths,
    required int exDay,
    required double amount,
  }) {
    final List<Map<String, dynamic>> list = [];
    final oneYearAgo = today.subtract(const Duration(days: 360));
    for (int y = today.year - 1; y <= today.year; y++) {
      for (final m in exMonths) {
        final ts = _unixSeconds(y, m, exDay);
        final dt = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
        if (!dt.isBefore(oneYearAgo) && !dt.isAfter(today)) {
          list.add({'date': ts, 'amount': amount});
        }
      }
    }
    list.sort((a, b) => (a['date'] as int).compareTo(b['date'] as int));
    return list;
  }

  /// 현재 날짜·환율에 맞춘 체험 포트폴리오(종목 + 6개월 자산 추이 + 시뮬레이션 설정) 생성
  static SamplePortfolioBundle create({
    required double exchangeRate,
    String ownerProfileId = 'default',
    String ownerProfileName = '내 프로필',
  }) {
    final rate = exchangeRate > 500 ? exchangeRate : 1400.0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final holdings = <Holding>[
      Holding(
        name: 'SCHD (미국 배당성장 ETF)',
        symbol: 'SCHD',
        type: AssetType.etf,
        account: AccountType.general,
        quantity: 320,
        price: 28.4 * rate,
        originalPrice: 28.4,
        currency: 'USD',
        dividends: _quarterlyDividends(
          today: today,
          exMonths: const [3, 6, 9, 12],
          exDay: 24,
          amount: 0.26,
        ),
        ownerProfileId: ownerProfileId,
        ownerProfileName: ownerProfileName,
      ),
      Holding(
        name: '리얼티인컴 (Realty Income)',
        symbol: 'O',
        type: AssetType.usStock,
        account: AccountType.general,
        quantity: 140,
        price: 57.8 * rate,
        originalPrice: 57.8,
        currency: 'USD',
        dividends: _monthlyDividends(
          today: today,
          exDay: 2,
          amount: 0.264,
        ),
        ownerProfileId: ownerProfileId,
        ownerProfileName: ownerProfileName,
      ),
      Holding(
        name: 'TIGER 미국배당다우존스',
        symbol: '458730.KS',
        type: AssetType.etf,
        account: AccountType.isa,
        quantity: 1200,
        price: 12450,
        originalPrice: 12450,
        currency: 'KRW',
        dividends: _monthlyDividends(
          today: today,
          exDay: 28,
          amount: 40.0,
        ),
        ownerProfileId: ownerProfileId,
        ownerProfileName: ownerProfileName,
      ),
      Holding(
        name: '삼성전자',
        symbol: '005930.KS',
        type: AssetType.koreanStock,
        account: AccountType.pension,
        quantity: 180,
        price: 62500,
        originalPrice: 62500,
        currency: 'KRW',
        dividends: _quarterlyDividends(
          today: today,
          exMonths: const [3, 6, 9, 12],
          exDay: 28,
          amount: 361.0,
        ),
        ownerProfileId: ownerProfileId,
        ownerProfileName: ownerProfileName,
      ),
      Holding(
        name: 'KODEX 미국S&P500',
        symbol: '379800.KS',
        type: AssetType.etf,
        account: AccountType.irp,
        quantity: 620,
        price: 18900,
        originalPrice: 18900,
        currency: 'KRW',
        dividends: _quarterlyDividends(
          today: today,
          exMonths: const [1, 4, 7, 10],
          exDay: 28,
          amount: 58.0,
        ),
        ownerProfileId: ownerProfileId,
        ownerProfileName: ownerProfileName,
      ),
    ];

    // 최근 6개월 자연스러운 우상향 자산 기록 스냅샷 생성
    const growthFactors = [0.855, 0.888, 0.912, 0.946, 0.974, 1.0];
    final List<AssetHistorySnapshot> history = [];
    for (int i = 0; i < growthFactors.length; i++) {
      final monthsAgo = growthFactors.length - 1 - i;
      final snapDate = monthsAgo == 0
          ? today
          : DateTime(today.year, today.month - monthsAgo, 25);
      final factor = growthFactors[i];
      final scaledHoldings = holdings
          .map(
            (h) => Holding(
              name: h.name,
              symbol: h.symbol,
              type: h.type,
              account: h.account,
              quantity: h.quantity,
              price: h.price * factor,
              originalPrice:
                  h.originalPrice != null ? h.originalPrice! * factor : null,
              currency: h.currency,
            ),
          )
          .toList();
      history.add(
        AssetHistorySnapshot.fromHoldings(
          holdings: scaledHoldings,
          date: snapDate,
        ),
      );
    }

    final settings = SimulationSettings(
      annualReturn: 8.5,
      dividendYield: 3.6,
      monthlyContribution: 1200000,
      contributionGrowth: 3.0,
      years: 15,
      targetAmount: 500000000,
      targetYears: 15,
    );

    return SamplePortfolioBundle(
      holdings: holdings,
      history: history,
      settings: settings,
    );
  }
}
