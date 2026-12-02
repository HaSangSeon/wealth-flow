import 'dart:convert';
import 'dart:math' as math;
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'asset_history.dart';

/// 계좌 구분
enum AccountType {
  general('일반'),
  pension('연금'),
  irp('IRP'),
  isa('ISA');

  const AccountType(this.label);
  final String label;
}

/// 자산 분류
enum AssetType {
  koreanStock('국내주식'),
  usStock('해외주식'),
  etf('ETF'),
  cash('현금/기타');

  const AssetType(this.label);
  final String label;
}

/// 보유 자산
class Holding {
  Holding({
    required this.name,
    this.symbol,
    required this.type,
    required this.account,
    required this.quantity,
    required this.price,
    this.originalPrice,
    this.currency,
    this.dividends,
    this.ownerProfileId,
    this.ownerProfileName,
  });

  String name;
  String? symbol;
  AssetType type;
  AccountType account;
  double quantity;
  double price; // KRW 환산가
  double? originalPrice; // 현지 통화 기준 원가
  String? currency; // 통화 코드 (USD, CAD, JPY 등)
  List<Map<String, dynamic>>? dividends; // 배당 이력 [{amount: 0.25, date: 1707489000}]
  String? ownerProfileId; // 런타임 소유 프로필 ID (다중 프로필 합산 조회용)
  String? ownerProfileName; // 런타임 소유 프로필 이름 (다중 프로필 합산 조회용)

  double get value => quantity * price;

  double get effectiveOriginalPrice => originalPrice ?? price;
  String get effectiveCurrency => currency ?? 'KRW';

  String formatOriginalPrice() {
    final cur = effectiveCurrency.toUpperCase();
    final p = effectiveOriginalPrice;
    
    // 이 숫자가 세 자릿수 콤마가 필요할 때 포맷팅을 돕는 로컬 함수
    String formatWithComma(double val, {int decimals = 2}) {
      final parts = val.toStringAsFixed(decimals).split('.');
      final whole = parts[0].replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
      return decimals > 0 ? '$whole.${parts[1]}' : whole;
    }

    if (cur == 'KRW') {
      // 원화는 소수점 제외
      return '₩${formatWithComma(p, decimals: 0)}';
    } else if (cur == 'USD') {
      return '\$${formatWithComma(p, decimals: 2)}';
    } else if (cur == 'CAD') {
      return 'C\$${formatWithComma(p, decimals: 2)}';
    } else if (cur == 'JPY') {
      return '¥${formatWithComma(p, decimals: 0)}';
    } else if (cur == 'EUR') {
      return '€${formatWithComma(p, decimals: 2)}';
    } else if (cur == 'GBP') {
      return '£${formatWithComma(p, decimals: 2)}';
    } else {
      return '$cur ${formatWithComma(p, decimals: 2)}';
    }
  }

  String formatOriginalValue() {
    final cur = effectiveCurrency.toUpperCase();
    final val = quantity * effectiveOriginalPrice;
    
    String formatWithComma(double v, {int decimals = 2}) {
      final parts = v.toStringAsFixed(decimals).split('.');
      final whole = parts[0].replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
      return decimals > 0 ? '$whole.${parts[1]}' : whole;
    }

    if (cur == 'KRW') {
      return '₩${formatWithComma(val, decimals: 0)}';
    } else if (cur == 'USD') {
      return '\$${formatWithComma(val, decimals: 2)}';
    } else if (cur == 'CAD') {
      return 'C\$${formatWithComma(val, decimals: 2)}';
    } else if (cur == 'JPY') {
      return '¥${formatWithComma(val, decimals: 0)}';
    } else if (cur == 'EUR') {
      return '€${formatWithComma(val, decimals: 2)}';
    } else if (cur == 'GBP') {
      return '£${formatWithComma(val, decimals: 2)}';
    } else {
      return '$cur ${formatWithComma(val, decimals: 2)}';
    }
  }

  String formatValueInKrw() {
    String formatWithComma(double v, {int decimals = 0}) {
      final parts = v.toStringAsFixed(decimals).split('.');
      final whole = parts[0].replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
      return decimals > 0 ? '$whole.${parts[1]}' : whole;
    }
    return '₩${formatWithComma(value, decimals: 0)}';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'symbol': symbol,
        'type': type.index,
        'account': account.index,
        'quantity': quantity,
        'price': price,
        'originalPrice': originalPrice,
        'currency': currency,
        'dividends': dividends,
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'];
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException('Invalid holding name');
    }

    final rawType = json['type'];
    if (rawType is! int || rawType < 0) {
      throw const FormatException('Invalid holding type');
    }
    final int rawTypeIndex = rawType;
    
    AssetType type;
    AccountType account;

    if (json.containsKey('account')) {
      final rawAccount = json['account'];
      if (rawTypeIndex >= AssetType.values.length ||
          rawAccount is! int ||
          rawAccount < 0 ||
          rawAccount >= AccountType.values.length) {
        throw const FormatException('Invalid holding type or account index');
      }
      type = AssetType.values[rawTypeIndex];
      account = AccountType.values[rawAccount];
    } else {
      // 구버전 데이터 마이그레이션
      if (rawTypeIndex > 5) {
        throw const FormatException('Invalid legacy holding type index');
      }
      if (rawTypeIndex == 3) { // 구 pension
        type = AssetType.etf;
        account = AccountType.pension;
      } else if (rawTypeIndex == 4) { // 구 irp
        type = AssetType.etf;
        account = AccountType.irp;
      } else if (rawTypeIndex == 5) { // 구 isa
        type = AssetType.koreanStock;
        account = AccountType.isa;
      } else {
        // 구 etf(0), koreanStock(1), usStock(2)
        account = AccountType.general;
        if (rawTypeIndex == 0) {
          type = AssetType.etf;
        } else if (rawTypeIndex == 1) {
          type = AssetType.koreanStock;
        } else {
          type = AssetType.usStock;
        }
      }
    }

    final rawQty = json['quantity'];
    final rawPrice = json['price'];
    if (rawQty is! num || !rawQty.isFinite || rawQty < 0 ||
        rawPrice is! num || !rawPrice.isFinite || rawPrice < 0) {
      throw const FormatException('Invalid holding quantity or price');
    }

    return Holding(
      name: rawName,
      symbol: json['symbol'] as String?,
      type: type,
      account: account,
      quantity: rawQty.toDouble(),
      price: rawPrice.toDouble(),
      originalPrice: json.containsKey('originalPrice')
          ? (json['originalPrice'] as num?)?.toDouble()
          : null,
      currency: json['currency'] as String?,
      dividends: json['dividends'] != null 
          ? (json['dividends'] as List<dynamic>)
              .map((d) => Map<String, dynamic>.from(d as Map))
              .toList()
          : null,
    );
  }
}

/// 시뮬레이션 설정
class SimulationSettings {
  double annualReturn;
  double dividendYield;
  double monthlyContribution;
  double contributionGrowth;
  int years;
  double targetAmount;
  int targetYears;

  SimulationSettings({
    this.annualReturn = 7,
    this.dividendYield = 3,
    this.monthlyContribution = 1000000,
    this.contributionGrowth = 0,
    this.years = 15,
    this.targetAmount = 1000000000.0,
    this.targetYears = 15,
  });

  Map<String, dynamic> toJson() => {
        'annualReturn': annualReturn,
        'dividendYield': dividendYield,
        'monthlyContribution': monthlyContribution,
        'contributionGrowth': contributionGrowth,
        'years': years,
        'targetAmount': targetAmount,
        'targetYears': targetYears,
      };

  factory SimulationSettings.fromJson(Map<String, dynamic> json) =>
      SimulationSettings(
        annualReturn: (json['annualReturn'] as num?)?.toDouble() ?? 7.0,
        dividendYield: (json['dividendYield'] as num?)?.toDouble() ?? 3.0,
        monthlyContribution: (json['monthlyContribution'] as num?)?.toDouble() ?? 1000000.0,
        contributionGrowth: 0.0,
        years: json['years'] as int? ?? 15,
        targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 1000000000.0,
        targetYears: json['targetYears'] as int? ?? 15,
      );
}

/// 연금 및 절세 계산기 설정
class PensionTaxSettings {
  bool incomeUnder55;
  double annualContributionPension;
  double annualContributionIRP;
  double isaMaturityAmount;
  double targetPensionTotal;
  int payoutYears;

  PensionTaxSettings({
    this.incomeUnder55 = true,
    this.annualContributionPension = 6000000.0,
    this.annualContributionIRP = 3000000.0,
    this.isaMaturityAmount = 30000000.0,
    this.targetPensionTotal = 300000000.0,
    this.payoutYears = 20,
  });

  Map<String, dynamic> toJson() => {
    'incomeUnder55': incomeUnder55,
    'annualContributionPension': annualContributionPension,
    'annualContributionIRP': annualContributionIRP,
    'isaMaturityAmount': isaMaturityAmount,
    'targetPensionTotal': targetPensionTotal,
    'payoutYears': payoutYears,
  };

  factory PensionTaxSettings.fromJson(Map<String, dynamic> json) => PensionTaxSettings(
    incomeUnder55: json['incomeUnder55'] as bool? ?? true,
    annualContributionPension: (json['annualContributionPension'] as num?)?.toDouble() ?? 6000000.0,
    annualContributionIRP: (json['annualContributionIRP'] as num?)?.toDouble() ?? 3000000.0,
    isaMaturityAmount: (json['isaMaturityAmount'] as num?)?.toDouble() ?? 30000000.0,
    targetPensionTotal: (json['targetPensionTotal'] as num?)?.toDouble() ?? 300000000.0,
    payoutYears: json['payoutYears'] as int? ?? 20,
  );
}

/// 시뮬레이션 차트 데이터 포인트
class ProjectionPoint {
  const ProjectionPoint({
    required this.year,
    required this.total,
    required this.simpleTotal,
    required this.contribution,
    required this.cumulativeContribution,
  });

  final int year;
  final double total;
  final double simpleTotal;
  final double contribution;
  final double cumulativeContribution;
}

/// 월 적립식 복리 계산을 수행하여 연도별 자산 추이를 산출하는 표준 금융 함수
List<ProjectionPoint> calculateProjectionPoints({
  required double initialAsset,
  required double monthlyContribution,
  required double annualReturnPercent,
  required double dividendYieldPercent,
  required double contributionGrowthPercent,
  required int years,
}) {
  var total = initialAsset;
  var simpleTotal = initialAsset;
  var simpleInterestAccumulated = 0.0;
  var monthly = monthlyContribution;
  var cumulativeContrib = 0.0;
  final points = <ProjectionPoint>[
    ProjectionPoint(
      year: 0,
      total: total,
      simpleTotal: total,
      contribution: 0,
      cumulativeContribution: 0,
    ),
  ];

  final r = annualReturnPercent / 100.0;
  final d = dividendYieldPercent / 100.0;
  
  // 주가성장률 월 실효수익률
  final monthlyCapitalRate = (1.0 + r > 0)
      ? (math.pow(1.0 + r, 1.0 / 12.0).toDouble() - 1.0)
      : (r / 12.0);
  
  // 배당수익률 월 지급률 (단리로 균등하게 지급된다고 가정)
  final monthlyDividendRate = d / 12.0;

  for (var year = 1; year <= years; year++) {
    final annualContribution = monthly * 12.0;
    cumulativeContrib += annualContribution;

    // 12개월 동안 매월 초 적립
    for (var m = 0; m < 12; m++) {
      // 복리 자산: (현재자산 + 이번달적립금) * (1 + 주가성장률 + 배당수익률)
      total = (total + monthly) * (1.0 + monthlyCapitalRate + monthlyDividendRate);
      
      // 단리 자산 (배당 미재투자): 주가성장률만 반영
      simpleTotal = (simpleTotal + monthly) * (1.0 + monthlyCapitalRate);
      
      // 이번 달 발생한 배당금 (이전 달까지의 단리 자산 기준)
      simpleInterestAccumulated += simpleTotal * monthlyDividendRate;
    }

    points.add(
      ProjectionPoint(
        year: year,
        total: total,
        simpleTotal: simpleTotal + simpleInterestAccumulated,
        contribution: annualContribution,
        cumulativeContribution: cumulativeContrib,
      ),
    );

    monthly *= (1.0 + contributionGrowthPercent / 100.0);
  }

  return points;
}

/// N년 후 최종 미래 자산 단일값 계산 (은퇴·목표 플래너 및 AI 조언 역산용)
double calculateCompoundFutureValue({
  required double initialAsset,
  required double monthlyContribution,
  required double annualReturnPercent,
  required double dividendYieldPercent,
  required double contributionGrowthPercent,
  required int years,
}) {
  if (years <= 0) return initialAsset;
  final points = calculateProjectionPoints(
    initialAsset: initialAsset,
    monthlyContribution: monthlyContribution,
    annualReturnPercent: annualReturnPercent,
    dividendYieldPercent: dividendYieldPercent,
    contributionGrowthPercent: contributionGrowthPercent,
    years: years,
  );
  return points.last.total;
}

/// 프로필 (가족 계좌 분리)
class Profile {
  Profile({required this.id, required this.name, this.avatarPath});
  
  String id;
  String name;
  String? avatarPath;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'avatarPath': avatarPath};
  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    name: json['name'] as String,
    avatarPath: json['avatarPath'] as String?,
  );
}

/// Hive 기반 로컬 저장소
class StorageService {
  static const String allProfilesId = '__all__';
  static const _holdingsKey = 'holdings';
  static const _settingsKey = 'simulation_settings';
  static const _pensionSettingsKey = 'pension_tax_settings';
  static const _assetHistoryKey = 'asset_history';
  static const _onboardingKey = 'onboarding_complete';
  static const _lastSyncedKey = 'last_synced_at';
  static const _displayUsdKey = 'display_usd';
  static const _exchangeRateKey = 'last_exchange_rate';
  static const _profilesKey = 'profiles';
  static const _activeProfileIdKey = 'active_profile_id';
  static const _boxName = 'wealth_flow';

  late Box _box;
  late String documentDirPath;

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    documentDirPath = (await getApplicationDocumentsDirectory()).path;
  }

  String? getAvatarAbsolutePath(String? path) {
    if (path == null) return null;
    final fileName = path.contains('/') ? path.split('/').last : path;
    return '$documentDirPath/$fileName';
  }

  /// 프로필 로드
  List<Profile> get profiles {
    final raw = _box.get(_profilesKey);
    if (raw == null) {
      return [Profile(id: 'default', name: '내 프로필')];
    }
    try {
      final list = jsonDecode(raw as String) as List<dynamic>;
      final parsed = list
          .map((item) => Profile.fromJson(item as Map<String, dynamic>))
          .where((p) => p.id != allProfilesId)
          .toList();
      return parsed.isNotEmpty ? parsed : [Profile(id: 'default', name: '내 프로필')];
    } catch (_) {
      return [Profile(id: 'default', name: '내 프로필')];
    }
  }

  void saveProfiles(List<Profile> profilesList) {
    final jsonList = profilesList
        .where((p) => p.id != allProfilesId)
        .map((p) => p.toJson())
        .toList();
    _box.put(_profilesKey, jsonEncode(jsonList));
  }

  String get activeProfileId => _box.get(_activeProfileIdKey, defaultValue: 'default') as String;
  set activeProfileId(String value) => _box.put(_activeProfileIdKey, value);

  bool get isAllProfilesMode => activeProfileId == allProfilesId;

  String _holdingsKeyForProfile(String profileId) =>
      profileId == 'default' ? _holdingsKey : '${_holdingsKey}_$profileId';
  String _settingsKeyForProfile(String profileId) =>
      profileId == 'default' ? _settingsKey : '${_settingsKey}_$profileId';

  String get _currentHoldingsKey => _holdingsKeyForProfile(activeProfileId);
  String get _currentSettingsKey => _settingsKeyForProfile(activeProfileId);
  String get _currentPensionSettingsKey => activeProfileId == 'default' ? _pensionSettingsKey : '${_pensionSettingsKey}_$activeProfileId';

  String _assetHistoryKeyForProfile(String profileId) =>
      profileId == 'default' ? _assetHistoryKey : '${_assetHistoryKey}_$profileId';

  /// 일별 자산 기록 로드 (날짜 오름차순, 전체 합산 모드 시 프로필별 최근 스냅샷 합산)
  List<AssetHistorySnapshot> loadAssetHistory({String? profileId}) {
    final targetId = profileId ?? activeProfileId;
    if (targetId == allProfilesId) {
      return _loadCombinedAssetHistory();
    }
    final key = _assetHistoryKeyForProfile(targetId);
    final raw = _box.get(key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw as String) as List<dynamic>;
      final parsed = list
          .map((item) => AssetHistorySnapshot.fromJson(item as Map<String, dynamic>))
          .toList();
      parsed.sort((a, b) => a.date.compareTo(b.date));
      return parsed;
    } catch (_) {
      return [];
    }
  }

  List<AssetHistorySnapshot> _loadCombinedAssetHistory() {
    final allProfiles = profiles;
    final Map<String, List<AssetHistorySnapshot>> perProfile = {};
    final Set<String> allDates = {};

    for (final p in allProfiles) {
      final hist = loadAssetHistory(profileId: p.id);
      if (hist.isNotEmpty) {
        perProfile[p.id] = hist;
        for (final snap in hist) {
          allDates.add(snap.date);
        }
      }
    }

    if (allDates.isEmpty) return [];
    final sortedDates = allDates.toList()..sort();
    final List<AssetHistorySnapshot> combined = [];

    for (final date in sortedDates) {
      double sumTotal = 0.0;
      final Map<AccountType, double> sumAccountTotals = {
        for (final acc in AccountType.values) acc: 0.0,
      };
      final List<AssetHoldingSnapshot> mergedHoldings = [];
      String latestRecordedAt = '${date}T00:00:00.000';

      for (final p in allProfiles) {
        final list = perProfile[p.id];
        if (list == null || list.isEmpty) continue;
        AssetHistorySnapshot? latestUpToDate;
        for (final snap in list) {
          if (snap.date.compareTo(date) <= 0) {
            latestUpToDate = snap;
          } else {
            break;
          }
        }
        if (latestUpToDate != null) {
          sumTotal += latestUpToDate.totalValue;
          for (final acc in AccountType.values) {
            sumAccountTotals[acc] =
                (sumAccountTotals[acc] ?? 0.0) + (latestUpToDate.accountTotals[acc] ?? 0.0);
          }
          mergedHoldings.addAll(latestUpToDate.holdings);
          if (latestUpToDate.date == date &&
              latestUpToDate.recordedAt.compareTo(latestRecordedAt) > 0) {
            latestRecordedAt = latestUpToDate.recordedAt;
          }
        }
      }

      combined.add(AssetHistorySnapshot(
        date: date,
        recordedAt: latestRecordedAt,
        totalValue: sumTotal,
        accountTotals: Map<AccountType, double>.unmodifiable(sumAccountTotals),
        holdings: List<AssetHoldingSnapshot>.unmodifiable(mergedHoldings),
      ));
    }

    return combined;
  }

  /// 일별 자산 기록 저장 (같은 날짜는 최신값으로 덮어쓰기, 날짜 오름차순)
  void saveAssetHistory(
    List<AssetHistorySnapshot> history, {
    String? profileId,
  }) {
    final targetId = profileId ?? activeProfileId;
    if (targetId == allProfilesId) return;
    final Map<String, AssetHistorySnapshot> dedup = {};
    for (final snap in history) {
      dedup[snap.date] = snap;
    }
    final sorted = dedup.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final key = _assetHistoryKeyForProfile(targetId);
    _box.put(key, jsonEncode(sorted.map((s) => s.toJson()).toList()));
  }

  /// 시세 갱신 정상 완료 시 프로필별 하루 1개 기록 저장 (같은 날은 최신값으로 갱신)
  AssetHistorySnapshot recordDailyAssetSnapshot({
    required List<Holding> holdings,
    DateTime? date,
    String? profileId,
  }) {
    final targetProfileId = profileId ?? activeProfileId;
    if (targetProfileId == allProfilesId) {
      final allProfiles = profiles;
      for (final p in allProfiles) {
        final pHoldings = holdings
            .where((h) => (h.ownerProfileId ?? allProfiles.first.id) == p.id)
            .toList();
        if (pHoldings.isNotEmpty) {
          recordDailyAssetSnapshot(
            holdings: pHoldings,
            date: date,
            profileId: p.id,
          );
        }
      }
      return AssetHistorySnapshot.fromHoldings(holdings: holdings, date: date);
    }
    final snapshot = AssetHistorySnapshot.fromHoldings(
      holdings: holdings,
      date: date,
    );
    final existing = loadAssetHistory(profileId: targetProfileId);
    final updated = [
      ...existing.where((item) => item.date != snapshot.date),
      snapshot,
    ];
    saveAssetHistory(updated, profileId: targetProfileId);
    return snapshot;
  }

  /// 모든 프로필의 총 자산 개수 조회 (프리미엄 제한용)
  int getTotalHoldingsCount() {
    int count = 0;
    for (var profile in profiles) {
      final key = _holdingsKeyForProfile(profile.id);
      final raw = _box.get(key);
      if (raw != null) {
        try {
          final list = jsonDecode(raw as String) as List<dynamic>;
          count += list.length;
        } catch (_) {}
      }
    }
    return count;
  }

  /// 특정 프로필의 보유 자산 로드
  List<Holding> loadHoldingsForProfile(String profileId, {String? profileName}) {
    final resolvedName = profileName ??
        profiles
            .where((p) => p.id == profileId)
            .map((p) => p.name)
            .firstOrNull ??
        '내 프로필';
    final raw = _box.get(_holdingsKeyForProfile(profileId));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw as String) as List<dynamic>;
      return list.map((item) {
        final h = Holding.fromJson(item as Map<String, dynamic>);
        h.ownerProfileId = profileId;
        h.ownerProfileName = resolvedName;
        return h;
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// 특정 프로필의 보유 자산 저장
  void saveHoldingsForProfile(String profileId, List<Holding> holdings) {
    if (profileId == allProfilesId) return;
    final jsonList = holdings.map((h) => h.toJson()).toList();
    _box.put(_holdingsKeyForProfile(profileId), jsonEncode(jsonList));
  }

  /// 프로필별 총 평가액 맵 조회 (프로필 선택 시트 및 합산 비중 표시용)
  Map<String, double> getProfileAssetTotals() {
    final Map<String, double> totals = {};
    for (final p in profiles) {
      final items = loadHoldingsForProfile(p.id, profileName: p.name);
      totals[p.id] = items.fold(0.0, (sum, h) => sum + h.value);
    }
    return totals;
  }

  /// 보유 자산 저장 (전체 합산 모드에서는 각 자산의 원래 소유 프로필별로 분리 저장)
  void saveHoldings(List<Holding> holdings) {
    if (isAllProfilesMode) {
      final allProfiles = profiles;
      final fallbackId = allProfiles.first.id;
      for (final p in allProfiles) {
        final profileHoldings = holdings
            .where((h) => (h.ownerProfileId ?? fallbackId) == p.id)
            .toList();
        saveHoldingsForProfile(p.id, profileHoldings);
      }
      return;
    }
    saveHoldingsForProfile(activeProfileId, holdings);
  }

  /// 보유 자산 로드 (전체 합산 모드에서는 모든 프로필의 자산을 통합 로드)
  List<Holding> loadHoldings() {
    if (isAllProfilesMode) {
      final List<Holding> combined = [];
      for (final p in profiles) {
        combined.addAll(loadHoldingsForProfile(p.id, profileName: p.name));
      }
      return combined;
    }
    final allProfiles = profiles;
    final targetProfile = allProfiles.firstWhere(
      (p) => p.id == activeProfileId,
      orElse: () => allProfiles.first,
    );
    return loadHoldingsForProfile(targetProfile.id, profileName: targetProfile.name);
  }

  /// 시뮬레이션 설정 저장
  void saveSettings(SimulationSettings settings) {
    _box.put(_currentSettingsKey, jsonEncode(settings.toJson()));
  }

  /// 시뮬레이션 설정 로드
  SimulationSettings loadSettings() {
    final raw = _box.get(_currentSettingsKey);
    if (raw == null) {
      if (isAllProfilesMode) {
        // 전체 합산 모드 최초 진입 시 저장된 개별 프로필 설정들을 합리적으로 결합
        final allProfiles = profiles;
        SimulationSettings? base;
        double sumMonthly = 0.0;
        double sumTarget = 0.0;
        int savedCount = 0;
        for (final p in allProfiles) {
          final pRaw = _box.get(_settingsKeyForProfile(p.id));
          if (pRaw != null) {
            try {
              final s = SimulationSettings.fromJson(
                jsonDecode(pRaw as String) as Map<String, dynamic>,
              );
              base ??= s;
              sumMonthly += s.monthlyContribution;
              sumTarget += s.targetAmount;
              savedCount++;
            } catch (_) {}
          }
        }
        if (base != null && savedCount > 0) {
          return SimulationSettings(
            annualReturn: base.annualReturn,
            dividendYield: base.dividendYield,
            monthlyContribution: sumMonthly.clamp(0.0, 5000000.0),
            contributionGrowth: base.contributionGrowth,
            years: base.years,
            targetAmount: sumTarget.clamp(10000000.0, 5000000000.0),
            targetYears: base.targetYears,
          );
        }
      }
      return SimulationSettings();
    }
    try {
      final json = jsonDecode(raw as String) as Map<String, dynamic>;
      return SimulationSettings.fromJson(json);
    } catch (_) {
      return SimulationSettings();
    }
  }

  /// 연금 및 절세 설정 저장
  void savePensionSettings(PensionTaxSettings settings) {
    _box.put(_currentPensionSettingsKey, jsonEncode(settings.toJson()));
  }

  /// 연금 및 절세 설정 로드
  PensionTaxSettings loadPensionSettings() {
    final raw = _box.get(_currentPensionSettingsKey);
    if (raw == null) return PensionTaxSettings();
    try {
      final json = jsonDecode(raw as String) as Map<String, dynamic>;
      return PensionTaxSettings.fromJson(json);
    } catch (_) {
      return PensionTaxSettings();
    }
  }

  static const _isPremiumKey = 'is_premium';

  /// 온보딩 완료 여부
  bool get isOnboardingComplete => _box.get(_onboardingKey, defaultValue: false) as bool;

  set isOnboardingComplete(bool value) => _box.put(_onboardingKey, value);

  /// 프리미엄 가입 여부
  bool get isPremium => _box.get(_isPremiumKey, defaultValue: false) as bool;

  set isPremium(bool value) => _box.put(_isPremiumKey, value);

  /// 테마 모드 저장 (0: system, 1: light, 2: dark)
  int get themeMode => _box.get('theme_mode', defaultValue: 0) as int;

  set themeMode(int value) => _box.put('theme_mode', value);

  /// 마지막 동기화 시간
  DateTime? get lastSyncedAt {
    final raw = _box.get(_lastSyncedKey);
    if (raw == null) return null;
    return DateTime.parse(raw as String);
  }

  set lastSyncedAt(DateTime? value) {
    if (value == null) {
      _box.delete(_lastSyncedKey);
    } else {
      _box.put(_lastSyncedKey, value.toIso8601String());
    }
  }

  /// USD 보기 여부
  bool get displayUsd => _box.get(_displayUsdKey, defaultValue: false) as bool;

  set displayUsd(bool value) => _box.put(_displayUsdKey, value);

  /// 마지막 환율
  double get lastExchangeRate => _box.get(_exchangeRateKey, defaultValue: 1350.0) as double;

  set lastExchangeRate(double value) => _box.put(_exchangeRateKey, value);

  static const _stockAlertEnabledKey = 'stock_alert_enabled';
  static const _stockAlertThresholdKey = 'stock_alert_threshold';

  /// 보유 종목 급등/급락 알림 활성화 여부 (현재 푸시 알림 비활성화)
  bool get stockAlertEnabled => _box.get(_stockAlertEnabledKey, defaultValue: false) as bool;

  set stockAlertEnabled(bool value) => _box.put(_stockAlertEnabledKey, value);

  /// 급등/급락 기준 퍼센트 (기본 5%)
  double get stockAlertThreshold => (_box.get(_stockAlertThresholdKey, defaultValue: 5.0) as num).toDouble();

  set stockAlertThreshold(double value) => _box.put(_stockAlertThresholdKey, value);

  /// 특정 종목에 오늘 이미 알림을 보냈는지 확인 (종목당 하루 1회 제한)
  bool isAlertSentToday(String symbol, String dateStr) {
    final key = 'alert_sent_${symbol}_$dateStr';
    return _box.get(key, defaultValue: false) as bool;
  }

  /// 특정 종목에 오늘 알림을 보냈음을 기록
  Future<void> markAlertSent(String symbol, String dateStr) async {
    final key = 'alert_sent_${symbol}_$dateStr';
    await _box.put(key, true);
  }

  /// 전체 자산 및 설정 데이터를 JSON 문자열로 백업 생성
  String exportBackupJson() {
    final Map<String, dynamic> backupData = {
      'app': 'WealthFlow',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profiles': profiles.map((p) => p.toJson()).toList(),
      'activeProfileId': activeProfileId,
      'profileData': <String, dynamic>{},
    };

    final profileDataMap = <String, dynamic>{};
    for (var profile in profiles) {
      final hKey = profile.id == 'default' ? _holdingsKey : '${_holdingsKey}_${profile.id}';
      final sKey = profile.id == 'default' ? _settingsKey : '${_settingsKey}_${profile.id}';
      final pKey = profile.id == 'default' ? _pensionSettingsKey : '${_pensionSettingsKey}_${profile.id}';
      final histKey = _assetHistoryKeyForProfile(profile.id);

      final holdingsRaw = _box.get(hKey);
      final settingsRaw = _box.get(sKey);
      final pensionRaw = _box.get(pKey);
      final historyRaw = _box.get(histKey);

      profileDataMap[profile.id] = {
        'holdings': holdingsRaw != null ? jsonDecode(holdingsRaw as String) : [],
        'simulationSettings': settingsRaw != null ? jsonDecode(settingsRaw as String) : null,
        'pensionSettings': pensionRaw != null ? jsonDecode(pensionRaw as String) : null,
        'assetHistory': historyRaw != null ? jsonDecode(historyRaw as String) : [],
      };
    }
    backupData['profileData'] = profileDataMap;

    return const JsonEncoder.withIndent('  ').convert(backupData);
  }

  /// 백업 JSON 문자열을 검증하고 복원
  bool importBackupJson(String jsonStr) {
    try {
      final dynamic decoded = jsonDecode(jsonStr);
      if (decoded is! Map<String, dynamic>) return false;
      final bool hasProfileData = decoded.containsKey('profileData');
      final bool hasLegacyHoldings = decoded.containsKey('holdings');
      if (!hasProfileData && !hasLegacyHoldings) {
        return false;
      }

      // 1. 사전 무결성 검증 (손상된 백업이 기존 데이터를 덮어쓰거나 빈 목록으로 처리되지 않도록 메모리에서 선검증)
      List<Profile>? validatedProfiles;
      if (decoded.containsKey('profiles')) {
        if (decoded['profiles'] is! List) return false;
        final rawProfiles = decoded['profiles'] as List;
        if (rawProfiles.isEmpty) return false;
        validatedProfiles = rawProfiles.map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid profile entry');
          }
          final p = Profile.fromJson(item);
          if (p.id.trim().isEmpty || p.name.trim().isEmpty) {
            throw const FormatException('Empty profile id or name');
          }
          return p;
        }).toList();
      }

      final Map<String, ({
        List<Holding> holdings,
        SimulationSettings? simSettings,
        PensionTaxSettings? pensionSettings,
        List<AssetHistorySnapshot>? assetHistory,
      })> validatedProfileData = {};
      List<Holding>? validatedLegacyHoldings;

      if (hasProfileData) {
        if (decoded['profileData'] is! Map) return false;
        final profileData = decoded['profileData'] as Map<String, dynamic>;
        if (profileData.isEmpty) return false;

        for (final entry in profileData.entries) {
          final profileId = entry.key;
          final data = entry.value;
          if (profileId.trim().isEmpty || data is! Map<String, dynamic>) {
            return false;
          }
          if (!data.containsKey('holdings') || data['holdings'] is! List) {
            return false;
          }
          final rawHoldings = data['holdings'] as List;
          final parsedHoldings = rawHoldings.map((h) {
            if (h is! Map<String, dynamic>) {
              throw const FormatException('Invalid holding item');
            }
            return Holding.fromJson(h);
          }).toList();

          SimulationSettings? parsedSim;
          if (data['simulationSettings'] != null) {
            if (data['simulationSettings'] is! Map<String, dynamic>) return false;
            parsedSim = SimulationSettings.fromJson(data['simulationSettings'] as Map<String, dynamic>);
          }

          PensionTaxSettings? parsedPension;
          if (data['pensionSettings'] != null) {
            if (data['pensionSettings'] is! Map<String, dynamic>) return false;
            parsedPension = PensionTaxSettings.fromJson(data['pensionSettings'] as Map<String, dynamic>);
          }

          List<AssetHistorySnapshot>? parsedHistory;
          if (data.containsKey('assetHistory') && data['assetHistory'] != null) {
            if (data['assetHistory'] is! List) return false;
            final rawHistory = data['assetHistory'] as List;
            parsedHistory = rawHistory.map((item) {
              if (item is! Map<String, dynamic>) {
                throw const FormatException('Invalid assetHistory item');
              }
              return AssetHistorySnapshot.fromJson(item);
            }).toList();
          }

          validatedProfileData[profileId] = (
            holdings: parsedHoldings,
            simSettings: parsedSim,
            pensionSettings: parsedPension,
            assetHistory: parsedHistory,
          );
        }
      } else if (hasLegacyHoldings) {
        if (decoded['holdings'] is! List) return false;
        final rawHoldings = decoded['holdings'] as List;
        validatedLegacyHoldings = rawHoldings.map((h) {
          if (h is! Map<String, dynamic>) {
            throw const FormatException('Invalid holding item');
          }
          return Holding.fromJson(h);
        }).toList();
      }

      // 2. 검증 완료된 데이터만 안전하게 반영
      if (validatedProfiles != null && validatedProfiles.isNotEmpty) {
        saveProfiles(validatedProfiles);
      }

      if (decoded.containsKey('activeProfileId') && decoded['activeProfileId'] is String) {
        final targetActiveId = (decoded['activeProfileId'] as String).trim();
        if (targetActiveId.isNotEmpty) {
          final currentProfiles = profiles;
          final isValidTarget = targetActiveId == allProfilesId ||
              currentProfiles.any((p) => p.id == targetActiveId);
          activeProfileId = isValidTarget
              ? targetActiveId
              : currentProfiles.first.id;
        }
      }

      if (hasProfileData) {
        validatedProfileData.forEach((profileId, bundle) {
          final hKey = profileId == 'default' ? _holdingsKey : '${_holdingsKey}_$profileId';
          final sKey = profileId == 'default' ? _settingsKey : '${_settingsKey}_$profileId';
          final pKey = profileId == 'default' ? _pensionSettingsKey : '${_pensionSettingsKey}_$profileId';
          final histKey = _assetHistoryKeyForProfile(profileId);

          _box.put(hKey, jsonEncode(bundle.holdings.map((h) => h.toJson()).toList()));
          if (bundle.simSettings != null) {
            _box.put(sKey, jsonEncode(bundle.simSettings!.toJson()));
          } else {
            _box.delete(sKey);
          }
          if (bundle.pensionSettings != null) {
            _box.put(pKey, jsonEncode(bundle.pensionSettings!.toJson()));
          } else {
            _box.delete(pKey);
          }
          if (bundle.assetHistory != null) {
            saveAssetHistory(bundle.assetHistory!, profileId: profileId);
          } else {
            _box.delete(histKey);
          }
        });
      } else if (validatedLegacyHoldings != null) {
        _box.put(
          _currentHoldingsKey,
          jsonEncode(validatedLegacyHoldings.map((h) => h.toJson()).toList()),
        );
      }

      return true;
    } catch (_) {
      return false;
    }
  }
}
