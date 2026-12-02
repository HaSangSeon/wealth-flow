import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'formatters.dart';
import 'models.dart';

/// 기존 가격·통화·배당 이력을 유지하고 수량만 변경한다.
Holding applyQuantityChange(Holding holding, double delta) {
  final rawQuantity = holding.quantity + delta;
  if (holding.type == AssetType.cash ||
      !delta.isFinite ||
      delta == 0 ||
      !rawQuantity.isFinite ||
      rawQuantity < -1e-9) {
    throw ArgumentError('유효하지 않은 수량 변경입니다.');
  }
  final cleanQuantity = rawQuantity.abs() < 1e-9
      ? 0.0
      : double.parse(rawQuantity.toStringAsFixed(6));

  return Holding(
    name: holding.name,
    symbol: holding.symbol,
    type: holding.type,
    account: holding.account,
    quantity: cleanQuantity,
    price: holding.price,
    originalPrice: holding.originalPrice,
    currency: holding.currency,
    dividends: holding.dividends,
    ownerProfileId: holding.ownerProfileId,
    ownerProfileName: holding.ownerProfileName,
  );
}

class QuantityAdjustmentSheet extends StatefulWidget {
  const QuantityAdjustmentSheet({super.key, required this.holding});
  final Holding holding;

  @override
  State<QuantityAdjustmentSheet> createState() =>
      _QuantityAdjustmentSheetState();
}

class _QuantityAdjustmentSheetState extends State<QuantityAdjustmentSheet> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: formatFullPrecision(widget.holding.quantity),
    );
  }

  double get _baseQuantity =>
      double.parse(widget.holding.quantity.toStringAsFixed(6));

  double? get _targetQuantity =>
      double.tryParse(_controller.text.replaceAll(',', ''));

  double get _effectiveTarget {
    final parsed = _targetQuantity;
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return _baseQuantity;
    }
    return double.parse(parsed.toStringAsFixed(6));
  }

  double get _delta =>
      double.parse((_effectiveTarget - _baseQuantity).toStringAsFixed(6));

  String? _validate(String? value) {
    final target = double.tryParse((value ?? '').replaceAll(',', ''));
    if (target == null || !target.isFinite || target < 0) {
      return '0 이상의 수량을 입력해주세요.';
    }
    final diff = double.parse((target - _baseQuantity).toStringAsFixed(6));
    if (diff == 0) {
      return '변경된 수량이 없습니다.';
    }
    return null;
  }

  void _setTargetQuantity(double newTarget) {
    final clamped = math.max(0.0, newTarget);
    final normalized =
        clamped.abs() < 1e-9 ? 0.0 : double.parse(clamped.toStringAsFixed(6));
    setState(() {
      _controller.text = formatFullPrecision(normalized);
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    });
  }

  void _stepBy(double step) {
    FocusScope.of(context).unfocus();
    final current = _targetQuantity ?? _baseQuantity;
    _setTargetQuantity(current + step);
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final delta = _delta;
      if (delta == 0) return;
      final exactDelta = (_effectiveTarget == 0)
          ? -widget.holding.quantity
          : delta;
      Navigator.pop(context, exactDelta);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final buyColor = isDark ? const Color(0xFF2E9E82) : primaryColor;
    final sellColor =
        isDark ? const Color(0xFFE57373) : const Color(0xFFD9534F);
    final neutralColor =
        isDark ? Colors.grey[400]! : const Color(0xFF7A7265);

    final targetParsed = _targetQuantity;
    final isValidTarget =
        targetParsed != null && targetParsed.isFinite && targetParsed >= 0;
    final next = isValidTarget ? _effectiveTarget : _baseQuantity;
    final delta = isValidTarget ? _delta : 0.0;
    final isBuy = delta > 0;
    final isSell = delta < 0;
    final activeColor = isBuy
        ? buyColor
        : isSell
            ? sellColor
            : primaryColor;

    final inputFillColor =
        isDark ? const Color(0xFF242424) : const Color(0xFFF7F5F0);
    final borderColor =
        isDark ? const Color(0xFF383838) : const Color(0xFFE4DFD5);
    final cardBgColor =
        isDark ? const Color(0xFF222222) : const Color(0xFFF9F7F3);

    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final systemBottomPadding =
        math.max(mediaQuery.viewPadding.bottom, mediaQuery.padding.bottom);
    final bottomSpacing = bottomInset > 0
        ? (bottomInset + 16.0)
        : (systemBottomPadding > 0 ? (systemBottomPadding + 24.0) : 20.0);

    final expectedValueKrw = next * widget.holding.price;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: bottomSpacing,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── 상단 드래그 핸들 ──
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

                // ── 헤더 (종목명 + 초기화 + 닫기) ──
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: activeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: activeColor,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.holding.name} · ${widget.holding.account.label}',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '현재 보유 ${formatQuantity(widget.holding.quantity)}주 · 단가 ${widget.holding.formatOriginalPrice()}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: neutralColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (delta != 0)
                      TextButton(
                        onPressed: () =>
                            _setTargetQuantity(widget.holding.quantity),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                        ),
                        child: Text(
                          '원래대로',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: neutralColor,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      iconSize: 20,
                      color:
                          isDark ? Colors.grey[400] : const Color(0xFF8C847A),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 메인 [ - ] 수량 [ + ] 업·다운 스테퍼 박스 ──
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: cardBgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: delta != 0
                          ? activeColor.withValues(alpha: 0.45)
                          : borderColor,
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    children: [
                      // 상태 배지 (매수 / 매도 / 현재 보유 수량)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: delta != 0
                              ? activeColor.withValues(alpha: 0.12)
                              : (isDark
                                  ? const Color(0xFF2E2E2E)
                                  : const Color(0xFFEBE6DD)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isBuy
                              ? '+${formatQuantity(delta)}주 추가 매수'
                              : isSell
                                  ? (next == 0
                                      ? '${formatQuantity(delta)}주 전량 매도'
                                      : '${formatQuantity(delta)}주 일부 매도')
                                  : '보유 수량 조절 (버튼 또는 숫자 터치)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: delta != 0 ? activeColor : neutralColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // [ - ]  [ 수량 입력/표시 ]  [ + ]
                      Row(
                        children: [
                          // 마이너스(-) 버튼 (매도/감소)
                          Material(
                            color: next > 0
                                ? sellColor.withValues(alpha: 0.12)
                                : (isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFEDE9E0)),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              key: const ValueKey('stepper_minus'),
                              onTap: next > 0 ? () => _stepBy(-1) : null,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.remove_rounded,
                                  size: 26,
                                  color: next > 0
                                      ? sellColor
                                      : (isDark
                                          ? Colors.grey[600]
                                          : const Color(0xFFB8B0A4)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // 중앙 수량 직접 입력 / 표시 필드
                          Expanded(
                            child: TextFormField(
                              controller: _controller,
                              textAlign: TextAlign.center,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              inputFormatters: [NumberInputFormatter()],
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1A1A1A),
                                letterSpacing: -0.5,
                              ),
                              decoration: InputDecoration(
                                suffixText: '주',
                                suffixStyle: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: neutralColor,
                                ),
                                filled: true,
                                fillColor: inputFillColor,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                      color: borderColor, width: 0.8),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                      color: borderColor, width: 0.8),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                      color: activeColor, width: 1.5),
                                ),
                              ),
                              validator: _validate,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // 플러스(+) 버튼 (매수/증가)
                          Material(
                            color: buyColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              key: const ValueKey('stepper_plus'),
                              onTap: () => _stepBy(1),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 26,
                                  color: buyColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 빠른 단위 증감 버튼 줄 (전량 매도 / -10 / -5 / +5 / +10)
                      Row(
                        children: [
                          Expanded(
                            flex: 12,
                            child: OutlinedButton(
                              onPressed: next > 0
                                  ? () {
                                      FocusScope.of(context).unfocus();
                                      _setTargetQuantity(0);
                                    }
                                  : null,
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                side: BorderSide(
                                  color: next > 0
                                      ? sellColor.withValues(alpha: 0.4)
                                      : borderColor,
                                  width: 0.8,
                                ),
                                backgroundColor: next > 0
                                    ? sellColor.withValues(alpha: 0.08)
                                    : Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                '전량 매도',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: next > 0 ? sellColor : neutralColor,
                                ),
                              ),
                            ),
                          ),
                          for (final step in [-10.0, -5.0, 5.0, 10.0]) ...[
                            const SizedBox(width: 5),
                            Expanded(
                              flex: 9,
                              child: OutlinedButton(
                                onPressed: (step < 0 && next <= 0)
                                    ? null
                                    : () => _stepBy(step),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  side: BorderSide(
                                      color: borderColor, width: 0.8),
                                  backgroundColor: inputFillColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  step > 0
                                      ? '+${step.toInt()}'
                                      : '${step.toInt()}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: step > 0
                                        ? buyColor
                                        : (next > 0 ? sellColor : neutralColor),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── 변경 요약 바 (수량 변화 & 예상 평가금액) ──
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: inputFillColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '보유 ${formatQuantity(widget.holding.quantity)}주 → 반영 후 ${formatQuantity(next)}주',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.grey[200]
                              : const Color(0xFF332E28),
                        ),
                      ),
                      if (widget.holding.price > 0)
                        Text(
                          formatCurrency(expectedValueKrw),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: delta != 0 ? activeColor : neutralColor,
                          ),
                        ),
                    ],
                  ),
                ),
                if (next == 0 && isSell) ...[
                  const SizedBox(height: 6),
                  Text(
                    '· 전량 매도 후에도 자산은 0주로 목록에 남습니다.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: sellColor,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // ── 하단 반영 버튼 ──
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: delta != 0 ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: activeColor,
                      disabledBackgroundColor: isDark
                          ? const Color(0xFF2C2C2C)
                          : const Color(0xFFE5E0D5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isBuy
                          ? '+${formatQuantity(delta)}주 매수 반영'
                          : isSell
                              ? '${formatQuantity(delta.abs())}주 매도 반영'
                              : '- / + 버튼으로 수량을 조절해주세요',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: delta != 0
                            ? Colors.white
                            : (isDark
                                ? Colors.grey[500]
                                : const Color(0xFF8C847A)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
