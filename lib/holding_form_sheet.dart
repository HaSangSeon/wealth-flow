import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'sample_portfolio.dart';
import 'yahoo_finance_service.dart';
import 'formatters.dart';

class HoldingFormSheet extends StatefulWidget {
  const HoldingFormSheet({
    super.key,
    this.initialHolding,
    this.lastExchangeRate,
  });

  final Holding? initialHolding;
  final double? lastExchangeRate;

  @override
  State<HoldingFormSheet> createState() => _HoldingFormSheetState();
}

class _HoldingFormSheetState extends State<HoldingFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _yahooService = YahooFinanceService();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final FocusNode _searchFocusNode;
  late final FocusNode _quantityFocusNode;
  AssetType? _type;
  AccountType? _account;
  String? _currency;
  double? _originalPrice;
  List<Map<String, dynamic>>? _dividends;

  final ValueNotifier<bool> _isLoadingPrice = ValueNotifier(false);
  final ValueNotifier<List<YahooFinanceSearchResult>> _searchResults =
      ValueNotifier([]);
  String _lastSearchQuery = '';
  String? _selectedSymbol;
  int _priceRequestToken = 0;
  PopularStockCategory _popularCategory = PopularStockCategory.korean;
  bool _showPopularPanel = true;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialHolding?.name ?? '');
    _lastSearchQuery = widget.initialHolding?.name ?? '';
    _quantityController = TextEditingController(
      text: widget.initialHolding != null
          ? formatFullPrecision(widget.initialHolding!.quantity)
          : '',
    );
    _priceController = TextEditingController(
      text: widget.initialHolding != null
          ? formatNumber(widget.initialHolding!.price)
          : '0',
    );
    _type = widget.initialHolding?.type ?? AssetType.koreanStock;
    _selectedSymbol = widget.initialHolding?.symbol;
    _account = widget.initialHolding?.account ?? AccountType.general;
    _currency = widget.initialHolding?.currency;
    _originalPrice = widget.initialHolding?.originalPrice;
    _dividends = widget.initialHolding?.dividends;

    _searchFocusNode = FocusNode();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _quantityFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _quantityFocusNode.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _searchResults.dispose();
    _isLoadingPrice.dispose();
    super.dispose();
  }

  void _onSearchFocusChanged() {
    if (!_searchFocusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted && !_searchFocusNode.hasFocus) {
          _searchResults.value = [];
        }
      });
    } else {
      if (_nameController.text.trim().isNotEmpty && _selectedSymbol == null) {
        _onSearchQueryChanged(_nameController.text);
      }
    }
  }

  void _onSearchQueryChanged(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _priceRequestToken++;
      _isLoadingPrice.value = false;
      _searchResults.value = [];
      _lastSearchQuery = query;
      setState(() {
        _selectedSymbol = null;
        _showPopularPanel = true;
        _type = widget.initialHolding?.type ?? AssetType.koreanStock;
        _priceController.text = '0';
        _currency = null;
        _originalPrice = null;
        _dividends = null;
      });
      return;
    }
    if (query == _lastSearchQuery) return;
    _lastSearchQuery = query;

    if (_selectedSymbol != null) {
      _priceRequestToken++;
      _isLoadingPrice.value = false;
      setState(() {
        _selectedSymbol = null;
        _showPopularPanel = true;
        _type = widget.initialHolding?.type ?? AssetType.koreanStock;
        _priceController.text = '0';
        _currency = null;
        _originalPrice = null;
        _dividends = null;
      });
    }

    final results = await _yahooService.searchStocks(query);
    if (_lastSearchQuery == query && mounted) {
      _searchResults.value = results;
    }
  }

  Future<void> _onSelectSearchResult(YahooFinanceSearchResult result) async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    final int requestToken = ++_priceRequestToken;
    final isKr = result.symbol.endsWith('.KS') || result.symbol.endsWith('.KQ');
    setState(() {
      _nameController.text = result.shortname;
      _lastSearchQuery = result.shortname;
      _selectedSymbol = result.symbol;
      _showPopularPanel = false;
      _priceController.text = '0';
      _originalPrice = null;
      _currency = isKr ? 'KRW' : 'USD';
      _dividends = null;
      _type = result.quoteType == 'ETF'
          ? AssetType.etf
          : (isKr ? AssetType.koreanStock : AssetType.usStock);
      _searchResults.value = [];
    });
    _isLoadingPrice.value = true;

    try {
      final details = await _yahooService.fetchStockDetails(result.symbol);
      if (!mounted || requestToken != _priceRequestToken || _selectedSymbol != result.symbol) {
        return;
      }
      if (details != null && details['price'] != null) {
        double price = (details['price'] as num).toDouble();
        final currency = (details['currency'] as String?)?.toUpperCase() ?? 'USD';

        if (currency != 'KRW') {
          double? exchangeRate = await _yahooService.fetchExchangeRate(currency);
          if (!mounted || requestToken != _priceRequestToken || _selectedSymbol != result.symbol) {
            return;
          }
          if (exchangeRate == null) {
            if (widget.initialHolding != null &&
                widget.initialHolding!.currency?.toUpperCase() == currency &&
                widget.initialHolding!.originalPrice != null &&
                widget.initialHolding!.originalPrice! > 0 &&
                widget.initialHolding!.price > 0) {
              exchangeRate =
                  widget.initialHolding!.price / widget.initialHolding!.originalPrice!;
            } else if (currency == 'USD' &&
                widget.lastExchangeRate != null &&
                widget.lastExchangeRate! > 0) {
              exchangeRate = widget.lastExchangeRate;
            }
          }
          if (exchangeRate == null || exchangeRate <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('환율 정보를 불러오지 못했습니다. 네트워크 확인 후 다시 선택해주세요.')),
            );
            return;
          }
          price = price * exchangeRate;
        }

        if (mounted && requestToken == _priceRequestToken && _selectedSymbol == result.symbol) {
          setState(() {
            _priceController.text = formatNumber(price);
            _currency = currency;
            _originalPrice = (details['price'] as num).toDouble();
            if (details['dividends'] != null) {
              _dividends = (details['dividends'] as List<dynamic>)
                  .map((d) => Map<String, dynamic>.from(d as Map))
                  .toList();
            } else {
              _dividends = [];
            }

            if (currency == 'KRW') {
              _type =
                  result.quoteType == 'ETF' ? AssetType.etf : AssetType.koreanStock;
            } else {
              _type =
                  result.quoteType == 'ETF' ? AssetType.etf : AssetType.usStock;
            }
          });
        }
      } else if (mounted && requestToken == _priceRequestToken) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('시세 정보를 불러오지 못했습니다. 네트워크 확인 후 다시 선택해주세요.')),
        );
      }
    } catch (_) {
      if (mounted && requestToken == _priceRequestToken) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('시세 정보를 불러오지 못했습니다. 네트워크 확인 후 다시 선택해주세요.')),
        );
      }
    } finally {
      if (mounted && requestToken == _priceRequestToken) {
        _isLoadingPrice.value = false;
      }
    }
  }

  Future<void> _onSelectPopularPreset(PopularStockPreset preset) async {
    HapticFeedback.selectionClick();
    setState(() => _showPopularPanel = false);
    await _onSelectSearchResult(preset.toSearchResult());
    if (mounted &&
        _selectedSymbol == preset.symbol &&
        _quantityController.text.trim().isEmpty) {
      _quantityFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.initialHolding != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final accentEmerald =
        isDark ? const Color(0xFF237A67) : const Color(0xFF156152);

    final surfaceBg = isDark ? const Color(0xFF161616) : const Color(0xFFFAF8F4);
    final cardBg = isDark ? const Color(0xFF212121) : Colors.white;
    final inputFillColor =
        isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF6F3EC);
    final borderColor =
        isDark ? const Color(0xFF323232) : const Color(0xFFE7E2D8);
    final mutedText = isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
    final bottomSpacing = bottomInset > 0
        ? (bottomInset + 16.0)
        : (systemBottomPadding > 0 ? (systemBottomPadding + 24.0) : 24.0);
    final maxSheetHeight = mediaQuery.size.height * 0.90;

    final parsedQty =
        double.tryParse(_quantityController.text.replaceAll(',', '')) ?? 0.0;
    final parsedPrice =
        double.tryParse(_priceController.text.replaceAll(',', '')) ?? 0.0;
    final estimatedKrw =
        _type == AssetType.cash ? parsedQty : (parsedQty * parsedPrice);

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 상단 고정 헤더 ──
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 14, 14),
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isEditMode
                            ? Icons.edit_note_rounded
                            : Icons.add_chart_rounded,
                        color: isDark ? const Color(0xFF34D399) : primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isEditMode ? '자산 수정' : '자산 추가',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1A1A1A),
                                  letterSpacing: -0.4,
                                ),
                              ),
                              if (_selectedSymbol != null &&
                                  _selectedSymbol!.isNotEmpty) ...[
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2E2E2E)
                                        : const Color(0xFFEBE6DD),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _selectedSymbol!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.grey[300]
                                          : const Color(0xFF5E574E),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            isEditMode
                                ? '보유 계좌와 수량을 최신 상태로 수정합니다'
                                : '국내·해외 주식 및 ETF 종목을 등록합니다',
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

          // ── 스크롤 가능한 본문 영역 ──
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomSpacing),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 카드 1: 종목 검색 & 보유 계좌 선택 ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor, width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. 종목명 검색 입력창
                          Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 14,
                                color: isDark
                                    ? const Color(0xFF34D399)
                                    : primaryColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '종목명',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.grey[200]
                                      : const Color(0xFF3B3630),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            focusNode: _searchFocusNode,
                            controller: _nameController,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                            ),
                            decoration: InputDecoration(
                              hintText: '예: 삼성전자, 애플, SCHD',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.grey[500]
                                    : const Color(0xFFA8A095),
                              ),
                              filled: true,
                              fillColor: inputFillColor,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 13),
                              suffixIcon: _nameController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.cancel_rounded,
                                          size: 18),
                                      color: isDark
                                          ? Colors.grey[500]
                                          : const Color(0xFFA8A095),
                                      onPressed: () {
                                        _nameController.clear();
                                        _onSearchQueryChanged('');
                                      },
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: borderColor, width: 0.8),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: borderColor, width: 0.8),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: accentEmerald, width: 1.5),
                              ),
                            ),
                            onChanged: _onSearchQueryChanged,
                            validator: (value) {
                              final trimmed = (value ?? '').trim();
                              if (trimmed.isEmpty) {
                                return '종목명을 입력해주세요';
                              }
                              if (_selectedSymbol == null) {
                                if (widget.initialHolding != null &&
                                    (widget.initialHolding!.symbol == null ||
                                        widget
                                            .initialHolding!.symbol!.isEmpty) &&
                                    trimmed == widget.initialHolding!.name) {
                                  return null;
                                }
                                return '검색 결과 목록에서 종목을 선택해주세요';
                              }
                              return null;
                            },
                          ),

                          // 실시간 검색 결과 드롭다운 (인라인 카드) / 신규 추가 시 인기 종목 빠른 선택 패널
                          ValueListenableBuilder<
                              List<YahooFinanceSearchResult>>(
                            valueListenable: _searchResults,
                            builder: (context, results, _) {
                              if (results.isEmpty) {
                                if (isEditMode) {
                                  return const SizedBox.shrink();
                                }
                                final chipAccent = isDark
                                    ? const Color(0xFF34D399)
                                    : primaryColor;
                                final isExpanded = _showPopularPanel ||
                                    _selectedSymbol == null;
                                final categoryPresets =
                                    popularPresetsFor(_popularCategory);

                                if (!isExpanded) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 9),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(
                                            () => _showPopularPanel = true);
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.bolt_rounded,
                                            size: 13.5,
                                            color: chipAccent,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '인기 종목에서 다른 종목 선택하기',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: chipAccent,
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 15,
                                            color: chipAccent,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.bolt_rounded,
                                            size: 13.5,
                                            color: chipAccent,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '인기 종목 빠른 선택',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: mutedText,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          const Spacer(),
                                          if (_selectedSymbol != null)
                                            GestureDetector(
                                              onTap: () => setState(() =>
                                                  _showPopularPanel = false),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '접기',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: mutedText,
                                                    ),
                                                  ),
                                                  Icon(
                                                    Icons
                                                        .keyboard_arrow_up_rounded,
                                                    size: 15,
                                                    color: mutedText,
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      // ── 3개 카테고리 미니 세그먼트 탭 ──
                                      Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: inputFillColor,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: borderColor,
                                            width: 0.7,
                                          ),
                                        ),
                                        child: Row(
                                          children: PopularStockCategory.values
                                              .map((cat) {
                                            final selected =
                                                _popularCategory == cat;
                                            return Expanded(
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  setState(() =>
                                                      _popularCategory = cat);
                                                },
                                                child: AnimatedContainer(
                                                  duration: const Duration(
                                                      milliseconds: 160),
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? (isDark
                                                            ? const Color(
                                                                0xFF1A3A32)
                                                            : Colors.white)
                                                        : Colors.transparent,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            7.5),
                                                    boxShadow: selected
                                                        ? [
                                                            BoxShadow(
                                                              color: Colors
                                                                  .black
                                                                  .withValues(
                                                                      alpha: isDark
                                                                          ? 0.25
                                                                          : 0.06),
                                                              blurRadius: 4,
                                                              offset:
                                                                  const Offset(
                                                                      0, 1),
                                                            ),
                                                          ]
                                                        : null,
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      cat.label,
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight: selected
                                                            ? FontWeight.w800
                                                            : FontWeight.w600,
                                                        color: selected
                                                            ? chipAccent
                                                            : mutedText,
                                                        letterSpacing: -0.2,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                      const SizedBox(height: 9),
                                      // ── 한눈에 보이는 Wrap 칩 그리드 ──
                                      Wrap(
                                        spacing: 6.5,
                                        runSpacing: 6.5,
                                        children:
                                            categoryPresets.map((preset) {
                                          final isSelected =
                                              _selectedSymbol == preset.symbol;
                                          return Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              onTap: () =>
                                                  _onSelectPopularPreset(
                                                      preset),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 160),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 11,
                                                        vertical: 6.5),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? chipAccent.withValues(
                                                          alpha: isDark
                                                              ? 0.22
                                                              : 0.12)
                                                      : inputFillColor,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? chipAccent
                                                        : borderColor,
                                                    width: isSelected
                                                        ? 1.15
                                                        : 0.8,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (isSelected) ...[
                                                      Icon(
                                                        Icons.check_rounded,
                                                        size: 12.5,
                                                        color: chipAccent,
                                                      ),
                                                      const SizedBox(width: 3.5),
                                                    ],
                                                    Text(
                                                      preset.label,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: isSelected
                                                            ? FontWeight.w800
                                                            : FontWeight.w700,
                                                        color: isSelected
                                                            ? chipAccent
                                                            : (isDark
                                                                ? Colors
                                                                    .grey[200]
                                                                : const Color(
                                                                    0xFF3A352E)),
                                                        letterSpacing: -0.2,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return Container(
                                margin: const EdgeInsets.only(top: 8),
                                constraints:
                                    const BoxConstraints(maxHeight: 196),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF282828)
                                      : const Color(0xFFFCFBF8),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color:
                                        accentEmerald.withValues(alpha: 0.35),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: isDark ? 0.35 : 0.08),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    itemCount: results.length,
                                    separatorBuilder: (context, index) =>
                                        Divider(
                                      height: 1,
                                      color: isDark
                                          ? const Color(0xFF353535)
                                          : const Color(0xFFEDE8DF),
                                    ),
                                    itemBuilder: (context, index) {
                                      final item = results[index];
                                      return Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () =>
                                              _onSelectSearchResult(item),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 10),
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: primaryColor
                                                        .withValues(alpha: 0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Icon(
                                                    Icons.show_chart_rounded,
                                                    size: 16,
                                                    color: isDark
                                                        ? const Color(
                                                            0xFF34D399)
                                                        : primaryColor,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        item.shortname,
                                                        style: TextStyle(
                                                          fontSize: 13.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: isDark
                                                              ? Colors.white
                                                              : const Color(
                                                                  0xFF1A1A1A),
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                      const SizedBox(height: 1),
                                                      Text(
                                                        '${item.symbol} · ${item.exchange}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: mutedText,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),

                          // 시세 조회 로딩 인디케이터
                          ValueListenableBuilder<bool>(
                            valueListenable: _isLoadingPrice,
                            builder: (context, isLoading, _) {
                              if (!isLoading) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 10, left: 2),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: isDark
                                            ? const Color(0xFF34D399)
                                            : primaryColor,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '실시간 시세 및 최신 환율 조회 중...',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? const Color(0xFF34D399)
                                            : primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Divider(
                              height: 1,
                              thickness: 0.7,
                              color: borderColor,
                            ),
                          ),

                          // 2. 계좌 구분 선택
                          Row(
                            children: [
                              Icon(
                                Icons.account_balance_outlined,
                                size: 14,
                                color: isDark
                                    ? const Color(0xFF34D399)
                                    : primaryColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '보유 계좌 선택',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.grey[200]
                                      : const Color(0xFF3B3630),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: inputFillColor,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: borderColor, width: 0.7),
                            ),
                            child: Row(
                              children: AccountType.values.map((account) {
                                final isSelected =
                                    (_account ?? AccountType.general) ==
                                        account;
                                return Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      FocusScope.of(context).unfocus();
                                      setState(() => _account = account);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 9),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? accentEmerald
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(9),
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: accentEmerald
                                                      .withValues(alpha: 0.24),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Center(
                                        child: Text(
                                          account.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? Colors.white
                                                : mutedText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── 카드 2: 보유 수량 / 금액 입력 ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor, width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.confirmation_number_outlined,
                                    size: 14,
                                    color: isDark
                                        ? const Color(0xFF34D399)
                                        : primaryColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '보유 수량',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? Colors.grey[200]
                                          : const Color(0xFF3B3630),
                                    ),
                                  ),
                                ],
                              ),
                              if (estimatedKrw > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '예상 ${formatCurrencyFull(estimatedKrw)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFF34D399)
                                          : primaryColor,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            focusNode: _quantityFocusNode,
                            controller: _quantityController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [NumberInputFormatter()],
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                color: isDark
                                    ? Colors.grey[500]
                                    : const Color(0xFFA8A095),
                              ),
                              suffixText: '주',
                              suffixStyle: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: mutedText,
                              ),
                              filled: true,
                              fillColor: inputFillColor,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: borderColor, width: 0.8),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: borderColor, width: 0.8),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: accentEmerald, width: 1.5),
                              ),
                            ),
                            validator: _numberValidator,
                          ),
                        ],
                      ),
                    ),

                    // ── 카드 3: 프리미엄 실시간 시세 & 평가액 히어로 카드 ──
                    if (_selectedSymbol != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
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
                                  .withValues(alpha: isDark ? 0.3 : 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF86EFAC),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  '실시간 시장 데이터 연동',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFD6EAE5),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _type?.label ?? '주식',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                            const SizedBox(height: 12),
                            if (_currency != null &&
                                _currency != 'KRW' &&
                                _originalPrice != null) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '시장 기준가 ($_currency)',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFC4E1DA),
                                    ),
                                  ),
                                  Text(
                                    '${_currency == 'USD' ? '\$' : _currency == 'CAD' ? 'C\$' : _currency == 'JPY' ? '¥' : _currency == 'EUR' ? '€' : _currency == 'GBP' ? '£' : '$_currency '}${formatNumber(_originalPrice!)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                            ],
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _currency != null && _currency != 'KRW'
                                      ? '원화 환산 단가'
                                      : '주당 현재가',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFFC4E1DA),
                                  ),
                                ),
                                Text(
                                  '₩${_priceController.text}',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (estimatedKrw > 0) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      '예상 평가금액',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFE5F4F0),
                                      ),
                                    ),
                                    Text(
                                      formatCurrencyFull(estimatedKrw),
                                      style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // ── 안내 박스 ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1F1F1F)
                            : const Color(0xFFF2EEE6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: mutedText,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '동일 계좌에 이미 있는 종목은 수량이 자동으로 합산됩니다.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 하단 저장 / 추가 CTA 버튼 ──
                    ValueListenableBuilder<bool>(
                      valueListenable: _isLoadingPrice,
                      builder: (context, isLoading, _) {
                        return SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: isLoading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: accentEmerald,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              isLoading
                                  ? '시세 불러오는 중...'
                                  : (widget.initialHolding == null
                                      ? '자산 추가하기'
                                      : '변경사항 저장하기'),
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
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

  String? _numberValidator(String? value) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', ''));
    if (parsed == null || parsed < 0) {
      return '숫자를 올바르게 입력해주세요';
    }
    return null;
  }

  void _submit() {
    if (_isLoadingPrice.value) return;
    if (!_formKey.currentState!.validate()) return;
    if (_type == null || _account == null) return;

    final trimmedName = _nameController.text.trim();
    final isLegacySymbollessStock = widget.initialHolding != null &&
        (widget.initialHolding!.symbol == null ||
            widget.initialHolding!.symbol!.isEmpty) &&
        widget.initialHolding!.type != AssetType.cash &&
        trimmedName == widget.initialHolding!.name;
    final isCashAsset =
        (_selectedSymbol == null || _selectedSymbol!.isEmpty) &&
            !isLegacySymbollessStock;

    final effectiveType = isCashAsset ? AssetType.cash : _type!;
    final quantity = double.parse(_quantityController.text.replaceAll(',', ''));
    final price = isCashAsset
        ? 1.0
        : (double.tryParse(_priceController.text.replaceAll(',', '')) ?? 0.0);

    if (!isCashAsset && price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('종목 시세를 불러오지 못해 저장할 수 없습니다. 다시 검색해 선택해주세요.')),
      );
      return;
    }

    final effectiveDividends = isCashAsset
        ? null
        : (_dividends ??
            (_selectedSymbol == widget.initialHolding?.symbol
                ? widget.initialHolding?.dividends
                : null));

    Navigator.of(context).pop(
      Holding(
        name: trimmedName,
        symbol: isCashAsset ? null : _selectedSymbol,
        type: effectiveType,
        account: _account!,
        quantity: quantity,
        price: price,
        originalPrice: isCashAsset ? null : _originalPrice,
        currency: isCashAsset ? null : _currency,
        dividends: effectiveDividends,
      ),
    );
  }
}
