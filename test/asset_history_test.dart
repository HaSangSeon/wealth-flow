import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:wealth_flow/asset_history.dart';
import 'package:wealth_flow/asset_history_widgets.dart';
import 'package:wealth_flow/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StorageService storage;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('wealth_flow_history_test_');
    Hive.init(tempDir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => tempDir.path,
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    storage = StorageService();
    await storage.init();
    storage.saveProfiles([Profile(id: 'default', name: '내 프로필')]);
    storage.activeProfileId = 'default';
    storage.saveHoldings([]);
    storage.saveAssetHistory([], profileId: 'default');
  });

  Holding makeSamsung({double qty = 10, double price = 70000}) => Holding(
        name: '삼성전자',
        symbol: '005930.KS',
        type: AssetType.koreanStock,
        account: AccountType.general,
        quantity: qty,
        price: price,
        originalPrice: price,
        currency: 'KRW',
      );

  Holding makeApple({double qty = 5, double price = 280000, double usd = 200}) =>
      Holding(
        name: 'Apple',
        symbol: 'AAPL',
        type: AssetType.usStock,
        account: AccountType.isa,
        quantity: qty,
        price: price,
        originalPrice: usd,
        currency: 'USD',
      );

  test('프로필별 기록 분리 및 같은 날 최신값 1건 갱신 테스트', () {
    storage.saveProfiles([
      Profile(id: 'default', name: '프로필 A'),
      Profile(id: 'profile_b', name: '프로필 B'),
    ]);

    // 프로필 A: 같은 날 두 번 기록 -> 1건만 유지되고 최신값으로 갱신
    storage.activeProfileId = 'default';
    storage.recordDailyAssetSnapshot(
      holdings: [makeSamsung(qty: 10, price: 70000)],
      date: DateTime(2026, 11, 10, 9, 0),
    );
    storage.recordDailyAssetSnapshot(
      holdings: [makeSamsung(qty: 10, price: 75000)],
      date: DateTime(2026, 11, 10, 15, 30),
    );

    // 프로필 B: 완전히 다른 자산 기록
    storage.activeProfileId = 'profile_b';
    storage.recordDailyAssetSnapshot(
      holdings: [makeApple(qty: 20, price: 300000, usd: 210)],
      date: DateTime(2026, 11, 10, 16, 0),
    );

    final historyA = storage.loadAssetHistory(profileId: 'default');
    final historyB = storage.loadAssetHistory(profileId: 'profile_b');

    expect(historyA.length, 1);
    expect(historyA.first.date, '2026-11-10');
    expect(historyA.first.totalValue, 750000);
    expect(historyA.first.accountTotals[AccountType.general], 750000);

    expect(historyB.length, 1);
    expect(historyB.first.totalValue, 6000000);
    expect(historyB.first.accountTotals[AccountType.isa], 6000000);
    expect(historyB.first.holdings.first.currency, 'USD');
  });

  test('현재 자산 수정·삭제 후에도 과거 기록(종목·가격·통화·계좌합계) 불변 보존 테스트', () {
    final currentHoldings = [
      makeSamsung(qty: 10, price: 70000),
      makeApple(qty: 5, price: 280000, usd: 200),
    ];
    storage.saveHoldings(currentHoldings);

    storage.recordDailyAssetSnapshot(
      holdings: currentHoldings,
      date: DateTime(2026, 10, 28),
    );

    // 현재 보유 자산을 수정하고 전체 삭제
    currentHoldings[0].quantity = 999;
    currentHoldings[0].price = 1000;
    storage.saveHoldings([]);
    expect(storage.loadHoldings(), isEmpty);

    // 과거 스냅샷은 원본 그대로 유지되어야 함
    final history = storage.loadAssetHistory();
    expect(history.length, 1);
    final snap = history.first;
    expect(snap.date, '2026-10-28');
    expect(snap.totalValue, 700000 + 1400000);
    expect(snap.accountTotals[AccountType.general], 700000);
    expect(snap.accountTotals[AccountType.isa], 1400000);
    expect(snap.holdings.length, 2);
    expect(snap.holdings[0].quantity, 10);
    expect(snap.holdings[0].price, 70000);
    expect(snap.holdings[0].currency, 'KRW');
    expect(snap.holdings[0].value, 700000);
    expect(snap.holdings[1].quantity, 5);
    expect(snap.holdings[1].originalPrice, 200);
    expect(snap.holdings[1].currency, 'USD');
    expect(snap.holdings[1].value, 1400000);
  });

  test('날짜별 집계: 월 마지막 기록 대표값·기록 없는 달 미채움·첫 기록 비교값 없음', () {
    final snaps = [
      // 8월: 2개 기록 -> 마지막 날짜(8/29)가 대표값
      AssetHistorySnapshot.fromHoldings(
        holdings: [makeSamsung(qty: 10, price: 60000)],
        date: DateTime(2026, 8, 5),
      ),
      AssetHistorySnapshot.fromHoldings(
        holdings: [makeSamsung(qty: 10, price: 65000)],
        date: DateTime(2026, 8, 29),
      ),
      // 9월: 기록 없음 (0원이나 임의값으로 채워지면 안 됨)
      // 10월: 1개 기록
      AssetHistorySnapshot.fromHoldings(
        holdings: [
          makeSamsung(qty: 10, price: 70000),
          makeApple(qty: 2, price: 250000, usd: 180),
        ],
        date: DateTime(2026, 10, 31),
      ),
      // 11월: 2개 기록 -> 마지막 날짜(11/27)가 대표값
      AssetHistorySnapshot.fromHoldings(
        holdings: [
          makeSamsung(qty: 10, price: 72000),
          makeApple(qty: 2, price: 260000, usd: 190),
        ],
        date: DateTime(2026, 11, 2),
      ),
      AssetHistorySnapshot.fromHoldings(
        holdings: [
          makeSamsung(qty: 10, price: 80000),
          makeApple(qty: 2, price: 300000, usd: 215),
        ],
        date: DateTime(2026, 11, 27),
      ),
    ];

    final monthly = buildMonthlyAssetSeries(snaps);
    // 8월, 10월, 11월만 존재 (9월 미생성)
    expect(monthly.map((m) => m.yearMonth).toList(), [
      '2026-08',
      '2026-10',
      '2026-11',
    ]);

    // 첫 기록(8월): 기준일 2026-08-29, 비교값 없음
    expect(monthly[0].snapshot.date, '2026-08-29');
    expect(monthly[0].snapshot.totalValue, 650000);
    expect(monthly[0].changeAmount, isNull);
    expect(monthly[0].changeRate, isNull);
    expect(monthly[0].previousSnapshot, isNull);
    expect(monthly[0].accountChangeAmount(AccountType.general), isNull);

    // 10월: 9월이 없으므로 비연속 직전 기록(8월) 대비 증감
    expect(monthly[1].snapshot.date, '2026-10-31');
    expect(monthly[1].snapshot.totalValue, 1200000);
    expect(monthly[1].isConsecutivePrevMonth, isFalse);
    expect(monthly[1].changeAmount, 1200000 - 650000);
    expect(monthly[1].accountChangeAmount(AccountType.general), 50000);
    expect(monthly[1].accountChangeAmount(AccountType.isa), 500000);

    // 11월: 마지막 날짜 2026-11-27, 연속 전월(10월) 대비 증감
    expect(monthly[2].snapshot.date, '2026-11-27');
    expect(monthly[2].snapshot.totalValue, 1400000);
    expect(monthly[2].isConsecutivePrevMonth, isTrue);
    expect(monthly[2].changeAmount, 200000);

    // 최근 6개월 슬롯: 6월~11월 중 기록 없는 달(6,7,9월)은 point == null
    final slots = buildRecentSixMonthSlots(monthly);
    expect(slots.length, 6);
    expect(slots.map((s) => s.yearMonth).toList(), [
      '2026-06',
      '2026-07',
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
    ]);
    expect(slots[0].point, isNull);
    expect(slots[1].point, isNull);
    expect(slots[2].point?.snapshot.date, '2026-08-29');
    expect(slots[3].point, isNull); // 9월은 0원이 아니라 null
    expect(slots[4].point?.snapshot.date, '2026-10-31');
    expect(slots[5].point?.snapshot.date, '2026-11-27');
  });

  test('백업·복원에 자산 기록 포함 및 기록 없는 구버전 백업 호환성 테스트', () {
    storage.saveProfiles([
      Profile(id: 'default', name: '기본'),
      Profile(id: 'sub', name: '서브'),
    ]);
    storage.activeProfileId = 'default';
    storage.saveHoldings([makeSamsung(qty: 10, price: 70000)]);
    storage.recordDailyAssetSnapshot(
      holdings: [makeSamsung(qty: 10, price: 70000)],
      date: DateTime(2026, 10, 31),
      profileId: 'default',
    );
    storage.recordDailyAssetSnapshot(
      holdings: [makeApple(qty: 5, price: 280000)],
      date: DateTime(2026, 11, 20),
      profileId: 'sub',
    );

    // 1. 신버전 백업 내보내기 -> 초기화 -> 복원
    final exported = storage.exportBackupJson();
    storage.saveAssetHistory([], profileId: 'default');
    storage.saveAssetHistory([], profileId: 'sub');
    expect(storage.loadAssetHistory(profileId: 'default'), isEmpty);

    expect(storage.importBackupJson(exported), isTrue);
    expect(storage.loadAssetHistory(profileId: 'default').length, 1);
    expect(
      storage.loadAssetHistory(profileId: 'default').first.date,
      '2026-10-31',
    );
    expect(storage.loadAssetHistory(profileId: 'sub').length, 1);
    expect(
      storage.loadAssetHistory(profileId: 'sub').first.totalValue,
      1400000,
    );

    // 2. 손상된 assetHistory 백업은 거부되고 기존 데이터 유지
    final corruptedMap = jsonDecode(exported) as Map<String, dynamic>;
    (corruptedMap['profileData'] as Map<String, dynamic>)['default']
        ['assetHistory'] = [
      {'date': 'invalid-date', 'totalValue': -100}
    ];
    expect(storage.importBackupJson(jsonEncode(corruptedMap)), isFalse);
    expect(storage.loadAssetHistory(profileId: 'default').length, 1);

    // 3. 구버전 백업(assetHistory 키 자체가 없음) 정상 복원
    final legacyV1Json = jsonEncode({
      'app': 'WealthFlow',
      'version': 1,
      'profiles': [
        {'id': 'default', 'name': '구버전 프로필'}
      ],
      'activeProfileId': 'default',
      'profileData': {
        'default': {
          'holdings': [makeSamsung(qty: 3, price: 70000).toJson()],
          'simulationSettings': null,
          'pensionSettings': null,
        }
      }
    });
    expect(storage.importBackupJson(legacyV1Json), isTrue);
    expect(storage.loadHoldings().length, 1);
    expect(storage.loadHoldings().first.quantity, 3);
    expect(storage.loadAssetHistory(profileId: 'default'), isEmpty);

    // 4. 초창기 구버전 백업(최상위 holdings만 존재) 정상 복원
    final legacyV0Json = jsonEncode({
      'holdings': [makeApple(qty: 2, price: 250000).toJson()],
    });
    expect(storage.importBackupJson(legacyV0Json), isTrue);
    expect(storage.loadHoldings().first.name, 'Apple');
  });

  testWidgets('UI 카드: 첫 기록 비교값 미표시 및 상세 시트 계좌별 비교 확인',
      (tester) async {
    final firstOnly = [
      AssetHistorySnapshot.fromHoldings(
        holdings: [makeSamsung(qty: 10, price: 70000)],
        date: DateTime(2026, 11, 27),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthlyAssetHistoryCard(history: firstOnly),
        ),
      ),
    );

    expect(find.text('월별 자산 기록·변화'), findsOneWidget);
    expect(find.text('기준일 2026.11.27'), findsOneWidget);
    expect(find.textContaining('투자 수익'), findsNothing);
    expect(find.textContaining('첫 월별 기록이 저장되었습니다'), findsOneWidget);

    // 2개월 기록일 때 '자산 증감' 표시 및 탭 시 상세 시트 오픈
    final twoMonths = [
      AssetHistorySnapshot.fromHoldings(
        holdings: [makeSamsung(qty: 10, price: 70000)],
        date: DateTime(2026, 10, 31),
      ),
      AssetHistorySnapshot.fromHoldings(
        holdings: [
          makeSamsung(qty: 10, price: 80000),
          makeApple(qty: 1, price: 300000, usd: 210),
        ],
        date: DateTime(2026, 11, 27),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthlyAssetHistoryCard(history: twoMonths),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('지난달 기록 대비 자산 증감'), findsOneWidget);
    expect(find.textContaining('투자 수익'), findsNothing);

    // 카드 탭 -> 상세 월별 기록 및 계좌 비교 시트 확인
    await tester.tap(find.text('월별 자산 기록·변화'));
    await tester.pumpAndSettle();

    expect(find.text('월별 자산 기록 · 계좌 비교'), findsOneWidget);
    expect(find.text('계좌별 자산 증감 비교'), findsOneWidget);
    expect(find.text('일반계좌'), findsOneWidget);
    expect(find.text('ISA'), findsWidgets);
  });
}
