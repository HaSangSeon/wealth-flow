import 'models.dart';

/// YYYY-MM-DD 형식의 날짜 키 생성 (로컬 날짜 기준)
String formatSnapshotDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// YYYY-MM-DD 문자열 유효성 검증
bool isValidSnapshotDateKey(String dateKey) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(dateKey);
  if (match == null) return false;
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  if (m < 1 || m > 12 || d < 1 || d > 31) return false;
  final parsed = DateTime(y, m, d);
  return parsed.year == y && parsed.month == m && parsed.day == d;
}

/// YYYY-MM-DD -> YYYY.MM.DD 표시용 포맷
String formatSnapshotDateDisplay(String dateKey) =>
    dateKey.replaceAll('-', '.');

/// YYYY-MM-DD -> M.DD 짧은 표시용 포맷
String formatSnapshotShortDate(String dateKey) {
  if (!isValidSnapshotDateKey(dateKey)) return dateKey;
  final parts = dateKey.split('-');
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);
  return '$month.$day';
}

/// 스냅샷 시점의 개별 보유 종목 불변 기록
class AssetHoldingSnapshot {
  const AssetHoldingSnapshot({
    required this.name,
    this.symbol,
    required this.type,
    required this.account,
    required this.quantity,
    required this.price,
    this.originalPrice,
    required this.currency,
    required this.value,
    required this.originalValue,
  });

  final String name;
  final String? symbol;
  final AssetType type;
  final AccountType account;
  final double quantity;
  final double price; // 원화 환산 단가
  final double? originalPrice; // 현지 통화 단가
  final String currency; // 통화 코드 (KRW, USD 등)
  final double value; // 원화 평가액
  final double originalValue; // 현지 통화 평가액

  factory AssetHoldingSnapshot.fromHolding(Holding holding) {
    final effCurrency = holding.effectiveCurrency.toUpperCase();
    final effOriginalPrice = holding.effectiveOriginalPrice;
    final krwVal = holding.quantity * holding.price;
    final origVal = holding.quantity * effOriginalPrice;
    return AssetHoldingSnapshot(
      name: holding.name,
      symbol: holding.symbol,
      type: holding.type,
      account: holding.account,
      quantity: holding.quantity,
      price: holding.price,
      originalPrice: holding.originalPrice,
      currency: effCurrency,
      value: krwVal.isFinite ? krwVal : 0.0,
      originalValue: origVal.isFinite ? origVal : 0.0,
    );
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
        'value': value,
        'originalValue': originalValue,
      };

  factory AssetHoldingSnapshot.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'];
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException('Invalid holding snapshot name');
    }

    final rawType = json['type'];
    final rawAccount = json['account'];
    if (rawType is! int ||
        rawType < 0 ||
        rawType >= AssetType.values.length ||
        rawAccount is! int ||
        rawAccount < 0 ||
        rawAccount >= AccountType.values.length) {
      throw const FormatException('Invalid holding snapshot type/account');
    }

    final rawQty = json['quantity'];
    final rawPrice = json['price'];
    final rawValue = json['value'];
    if (rawQty is! num ||
        !rawQty.isFinite ||
        rawQty < 0 ||
        rawPrice is! num ||
        !rawPrice.isFinite ||
        rawPrice < 0 ||
        rawValue is! num ||
        !rawValue.isFinite ||
        rawValue < 0) {
      throw const FormatException('Invalid holding snapshot numeric field');
    }

    final rawOrigPrice = json['originalPrice'];
    if (rawOrigPrice != null &&
        (rawOrigPrice is! num || !rawOrigPrice.isFinite || rawOrigPrice < 0)) {
      throw const FormatException('Invalid holding snapshot originalPrice');
    }

    final rawOrigVal = json['originalValue'];
    if (rawOrigVal != null &&
        (rawOrigVal is! num || !rawOrigVal.isFinite || rawOrigVal < 0)) {
      throw const FormatException('Invalid holding snapshot originalValue');
    }

    final rawSymbol = json['symbol'];
    if (rawSymbol != null && rawSymbol is! String) {
      throw const FormatException('Invalid holding snapshot symbol');
    }

    final rawCurrency = json['currency'];
    if (rawCurrency != null &&
        (rawCurrency is! String || rawCurrency.trim().isEmpty)) {
      throw const FormatException('Invalid holding snapshot currency');
    }
    final currency = rawCurrency is String
        ? rawCurrency.trim().toUpperCase()
        : 'KRW';

    final qty = rawQty.toDouble();
    final price = rawPrice.toDouble();
    final origPrice = rawOrigPrice?.toDouble();
    final origVal = rawOrigVal?.toDouble() ?? (qty * (origPrice ?? price));

    return AssetHoldingSnapshot(
      name: rawName,
      symbol: rawSymbol as String?,
      type: AssetType.values[rawType],
      account: AccountType.values[rawAccount],
      quantity: qty,
      price: price,
      originalPrice: origPrice,
      currency: currency,
      value: rawValue.toDouble(),
      originalValue: origVal,
    );
  }
}

/// 일별 자산 스냅샷 (프로필당 하루 1개 저장, 같은 날은 최신값으로 갱신)
class AssetHistorySnapshot {
  const AssetHistorySnapshot({
    required this.date,
    required this.recordedAt,
    required this.totalValue,
    required this.accountTotals,
    required this.holdings,
  });

  final String date; // YYYY-MM-DD
  final String recordedAt; // ISO8601
  final double totalValue; // 총자산 (KRW)
  final Map<AccountType, double> accountTotals; // 계좌별 합계 (KRW)
  final List<AssetHoldingSnapshot> holdings; // 종목별 불변 스냅샷

  String get yearMonth => date.substring(0, 7); // YYYY-MM

  DateTime get dateTime {
    final parts = date.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  factory AssetHistorySnapshot.fromHoldings({
    required List<Holding> holdings,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();
    final snapshots = holdings
        .map((h) => AssetHoldingSnapshot.fromHolding(h))
        .toList(growable: false);

    final Map<AccountType, double> accTotals = {
      for (final account in AccountType.values) account: 0.0,
    };
    double total = 0.0;
    for (final item in snapshots) {
      total += item.value;
      accTotals[item.account] = (accTotals[item.account] ?? 0.0) + item.value;
    }

    return AssetHistorySnapshot(
      date: formatSnapshotDateKey(now),
      recordedAt: now.toIso8601String(),
      totalValue: total,
      accountTotals: Map<AccountType, double>.unmodifiable(accTotals),
      holdings: List<AssetHoldingSnapshot>.unmodifiable(snapshots),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'recordedAt': recordedAt,
        'totalValue': totalValue,
        'accountTotals': {
          for (final entry in accountTotals.entries)
            entry.key.name: entry.value,
        },
        'holdings': holdings.map((h) => h.toJson()).toList(),
      };

  factory AssetHistorySnapshot.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'];
    if (rawDate is! String || !isValidSnapshotDateKey(rawDate)) {
      throw const FormatException('Invalid snapshot date');
    }

    final rawTotal = json['totalValue'];
    if (rawTotal is! num || !rawTotal.isFinite || rawTotal < 0) {
      throw const FormatException('Invalid snapshot totalValue');
    }

    final rawAccTotals = json['accountTotals'];
    if (rawAccTotals is! Map) {
      throw const FormatException('Invalid snapshot accountTotals');
    }
    final Map<AccountType, double> parsedAccountTotals = {
      for (final account in AccountType.values) account: 0.0,
    };
    for (final entry in rawAccTotals.entries) {
      final key = entry.key;
      final val = entry.value;
      if (key is! String || val is! num || !val.isFinite || val < 0) {
        throw const FormatException('Invalid accountTotal entry');
      }
      final matched =
          AccountType.values.where((a) => a.name == key).firstOrNull;
      if (matched == null) {
        throw const FormatException('Unknown account key in accountTotals');
      }
      parsedAccountTotals[matched] = val.toDouble();
    }

    final rawHoldings = json['holdings'];
    if (rawHoldings is! List) {
      throw const FormatException('Invalid snapshot holdings');
    }
    final parsedHoldings = rawHoldings.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid holding snapshot entry');
      }
      return AssetHoldingSnapshot.fromJson(item);
    }).toList(growable: false);

    final rawRecordedAt = json['recordedAt'];
    if (rawRecordedAt != null && rawRecordedAt is! String) {
      throw const FormatException('Invalid snapshot recordedAt');
    }
    final recordedAt = (rawRecordedAt is String && rawRecordedAt.isNotEmpty)
        ? rawRecordedAt
        : '${rawDate}T00:00:00.000';

    return AssetHistorySnapshot(
      date: rawDate,
      recordedAt: recordedAt,
      totalValue: rawTotal.toDouble(),
      accountTotals:
          Map<AccountType, double>.unmodifiable(parsedAccountTotals),
      holdings: List<AssetHoldingSnapshot>.unmodifiable(parsedHoldings),
    );
  }
}

/// 월별 대표 기록 (해당 월의 마지막 날짜 기록을 대표값으로 사용)
class MonthlyAssetPoint {
  const MonthlyAssetPoint({
    required this.yearMonth,
    required this.snapshot,
    this.previousSnapshot,
    this.changeAmount,
    this.changeRate,
    required this.isConsecutivePrevMonth,
  });

  final String yearMonth; // YYYY-MM
  final AssetHistorySnapshot snapshot;
  final AssetHistorySnapshot? previousSnapshot;
  final double? changeAmount; // 첫 기록은 null
  final double? changeRate; // 첫 기록이거나 이전 자산 0원일 때 null
  final bool isConsecutivePrevMonth; // 직전 달(연속 월) 기록인지 여부

  int get year => int.parse(yearMonth.split('-')[0]);
  int get month => int.parse(yearMonth.split('-')[1]);

  /// 특정 계좌의 이전 기록 대비 자산 증감액 (첫 기록이면 null)
  double? accountChangeAmount(AccountType account) {
    if (previousSnapshot == null) return null;
    final current = snapshot.accountTotals[account] ?? 0.0;
    final prev = previousSnapshot!.accountTotals[account] ?? 0.0;
    return current - prev;
  }
}

/// 최근 6개월 그래프 슬롯 (기록 없는 달은 point == null 유지, 0원 채우기 금지)
class RecentMonthSlot {
  const RecentMonthSlot({
    required this.yearMonth,
    required this.year,
    required this.month,
    this.point,
  });

  final String yearMonth;
  final int year;
  final int month;
  final MonthlyAssetPoint? point;
}

/// 두 YYYY-MM 문자열이 정확히 1개월 차이(prev -> curr)인지 확인
bool _isConsecutiveMonth(String prevYm, String currYm) {
  final pParts = prevYm.split('-');
  final cParts = currYm.split('-');
  final pYear = int.parse(pParts[0]);
  final pMonth = int.parse(pParts[1]);
  final cYear = int.parse(cParts[0]);
  final cMonth = int.parse(cParts[1]);
  final nextYear = pMonth == 12 ? pYear + 1 : pYear;
  final nextMonth = pMonth == 12 ? 1 : pMonth + 1;
  return nextYear == cYear && nextMonth == cMonth;
}

/// 일별 스냅샷 리스트를 월별 대표 기록(그달 마지막 기록) 시계열로 집계
/// - 기록 없는 달은 생성하거나 0원으로 채우지 않는다.
/// - 첫 기록에는 비교값(changeAmount, changeRate, previousSnapshot)을 null로 둔다.
List<MonthlyAssetPoint> buildMonthlyAssetSeries(
  List<AssetHistorySnapshot> dailySnapshots,
) {
  if (dailySnapshots.isEmpty) return const [];

  final Map<String, AssetHistorySnapshot> latestByMonth = {};
  for (final snap in dailySnapshots) {
    final ym = snap.yearMonth;
    final existing = latestByMonth[ym];
    if (existing == null || snap.date.compareTo(existing.date) >= 0) {
      latestByMonth[ym] = snap;
    }
  }

  final sortedMonths = latestByMonth.keys.toList()..sort();
  final List<MonthlyAssetPoint> result = [];

  for (int i = 0; i < sortedMonths.length; i++) {
    final ym = sortedMonths[i];
    final current = latestByMonth[ym]!;
    if (i == 0) {
      result.add(MonthlyAssetPoint(
        yearMonth: ym,
        snapshot: current,
        previousSnapshot: null,
        changeAmount: null,
        changeRate: null,
        isConsecutivePrevMonth: false,
      ));
    } else {
      final prev = latestByMonth[sortedMonths[i - 1]]!;
      final diff = current.totalValue - prev.totalValue;
      final rate = prev.totalValue > 0 ? (diff / prev.totalValue) * 100.0 : null;
      result.add(MonthlyAssetPoint(
        yearMonth: ym,
        snapshot: current,
        previousSnapshot: prev,
        changeAmount: diff,
        changeRate: rate,
        isConsecutivePrevMonth: _isConsecutiveMonth(prev.yearMonth, ym),
      ));
    }
  }

  return result;
}

/// 최근 6개월 슬롯 생성 (최신 기록 월 또는 기준 월 포함 과거 6개월)
/// 기록이 없는 달은 point == null 그대로 반환한다.
List<RecentMonthSlot> buildRecentSixMonthSlots(
  List<MonthlyAssetPoint> monthlySeries, {
  DateTime? referenceDate,
}) {
  final anchor = monthlySeries.isNotEmpty
      ? DateTime(monthlySeries.last.year, monthlySeries.last.month)
      : DateTime(
          (referenceDate ?? DateTime.now()).year,
          (referenceDate ?? DateTime.now()).month,
        );

  final Map<String, MonthlyAssetPoint> byYm = {
    for (final p in monthlySeries) p.yearMonth: p,
  };

  final List<RecentMonthSlot> slots = [];
  for (int offset = 5; offset >= 0; offset--) {
    final dt = DateTime(anchor.year, anchor.month - offset, 1);
    final ym =
        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
    slots.add(RecentMonthSlot(
      yearMonth: ym,
      year: dt.year,
      month: dt.month,
      point: byYm[ym],
    ));
  }
  return slots;
}
