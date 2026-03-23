import '../models/stock_data.dart';
import 'pattern_detector.dart';

/// Combined Signal Engine — S&R + Trend + M/W Pattern
///
/// Decision matrix:
/// ┌─────────────────┬──────────────┬──────────────┬──────────────┐
/// │ S&R Zone        │ Trend        │ Pattern      │ Signal       │
/// ├─────────────────┼──────────────┼──────────────┼──────────────┤
/// │ Near support    │ Uptrend      │ W confirmed  │ STRONG BUY   │
/// │ Near support    │ Uptrend      │ W forming    │ BUY          │
/// │ Near support    │ Sideways     │ W confirmed  │ BUY          │
/// │ Near resistance │ Downtrend    │ M confirmed  │ STRONG SELL  │
/// │ Near resistance │ Downtrend    │ M forming    │ SELL         │
/// │ Near resistance │ Sideways     │ M confirmed  │ SELL         │
/// │ Near resistance │ Uptrend      │ M confirmed  │ SELL (reversal)│
/// │ Anything        │ Any          │ None/forming │ HOLD         │
/// └─────────────────┴──────────────┴──────────────┴──────────────┘
///
/// Volume confirmation adds weight but does NOT override pattern logic.
class SREngine {
  static const double _proximityThreshold = 0.03;
  static const double _volumeSurgeThreshold = 1.20;

  static SignalResult analyze({
    required StockData stock,
    required List<double> supports,
    required List<double> resistances,
  }) {
    final price = stock.currentPrice;
    final volume = stock.volume;
    final avgVolume = stock.averageVolume > 0 ? stock.averageVolume : volume;
    final wkHigh = stock.fiftyTwoWeekHigh;
    final wkLow = stock.fiftyTwoWeekLow;
    final wkRange = (wkHigh - wkLow).abs();
    final trend = stock.trend;

    // ── Volume ────────────────────────────────────────────────────────────
    final double volumeRatio = avgVolume > 0 ? volume / avgVolume : 1.0;
    final bool volumeConfirmed = volumeRatio >= _volumeSurgeThreshold;

    // ── 52-week position ──────────────────────────────────────────────────
    final double wkPos = wkRange > 0 ? (price - wkLow) / wkRange : 0.5;

    // ── S&R proximity ─────────────────────────────────────────────────────
    bool nearSupport = false;
    bool nearResistance = false;
    double bestSupportProx = 0.0;
    double bestResistProx = 0.0;

    for (final s in supports.where((v) => v > 0)) {
      final prox = 1.0 - ((price - s).abs() / s);
      if (prox > bestSupportProx) bestSupportProx = prox;
      if ((price - s).abs() / s <= _proximityThreshold) nearSupport = true;
    }
    for (final r in resistances.where((v) => v > 0)) {
      final prox = 1.0 - ((price - r).abs() / r);
      if (prox > bestResistProx) bestResistProx = prox;
      if ((price - r).abs() / r <= _proximityThreshold) nearResistance = true;
    }

    // ── M / W Pattern detection ───────────────────────────────────────────
    final patternResult = PatternDetector.detect(
      candles: stock.candles,
      currentPrice: price,
      trend: trend,
    );
    final isM = patternResult.pattern == PatternType.mPattern;
    final isW = patternResult.pattern == PatternType.wPattern;
    final patternConfirmed = patternResult.isConfirmed;

    // ── Score ─────────────────────────────────────────────────────────────
    double rawScore = (bestSupportProx.clamp(0, 1) * 0.35) +
        ((volumeRatio / 2.0).clamp(0, 1) * 0.25) +
        (wkPos.clamp(0, 1) * 0.15);

    // Pattern & trend bonuses
    if (isW && patternConfirmed) rawScore += 0.20;
    else if (isW) rawScore += 0.08;
    if (isM && patternConfirmed) rawScore += 0.05; // M = sell, not a buy score
    if (trend == TrendDirection.uptrend && isW) rawScore += 0.05;
    if (trend == TrendDirection.downtrend && isM) rawScore += 0.05;

    final int score = (rawScore * 100).round().clamp(0, 100);

    // ── Confirmations & Warnings ──────────────────────────────────────────
    final confirmations = <String>[];
    final warnings = <String>[];

    if (volumeConfirmed) confirmations.add('Volume surge ${volumeRatio.toStringAsFixed(1)}× avg');
    if (trend == TrendDirection.uptrend) confirmations.add('Uptrend confirmed (HH + HL)');
    if (trend == TrendDirection.downtrend) confirmations.add('Downtrend confirmed (LH + LL)');
    if (isW && patternConfirmed) confirmations.add('W-pattern neckline broken ↑');
    if (isM && patternConfirmed) confirmations.add('M-pattern neckline broken ↓');
    if (nearSupport) confirmations.add('Price at support zone');
    if (nearResistance) warnings.add('Near resistance — caution');
    if (isM && !patternConfirmed) warnings.add('M-pattern forming — neckline not yet broken');
    if (isW && !patternConfirmed) warnings.add('W-pattern forming — neckline not yet broken');
    if (trend == TrendDirection.downtrend && isW && !patternConfirmed) {
      warnings.add('W-pattern in downtrend — wait for neckline break');
    }
    if (trend == TrendDirection.uptrend && isM && patternConfirmed) {
      warnings.add('Trend reversal possible — M-pattern overrides uptrend');
    }

    // ── Signal Decision ───────────────────────────────────────────────────
    SignalType signal;
    String reason;

    // SELL conditions — M-pattern is the primary trigger
    if (isM && patternConfirmed && (nearResistance || trend == TrendDirection.downtrend || trend == TrendDirection.uptrend)) {
      signal = SignalType.sell;
      reason = 'M-pattern (double top) CONFIRMED with neckline break. '
          '${trend == TrendDirection.uptrend ? "Trend reversal signal — " : ""}'
          'Price broke below neckline ₹${patternResult.mNeckline?.toStringAsFixed(0)}. '
          '${volumeConfirmed ? "Volume surge confirms the breakdown. " : ""}'
          'Strong SELL signal.';
    }
    // BUY conditions — W-pattern is the primary trigger
    else if (isW && patternConfirmed && (nearSupport || trend == TrendDirection.uptrend)) {
      signal = SignalType.buy;
      reason = 'W-pattern (double bottom) CONFIRMED with neckline break. '
          '${trend == TrendDirection.uptrend ? "Uptrend continuation — " : ""}'
          'Price broke above neckline ₹${patternResult.wNeckline?.toStringAsFixed(0)}. '
          '${volumeConfirmed ? "Volume surge confirms the breakout. " : ""}'
          'Strong BUY signal.';
    }
    // M forming — not yet confirmed, caution
    else if (isM && !patternConfirmed) {
      signal = SignalType.hold;
      reason = 'M-pattern is forming near resistance but neckline '
          '(₹${patternResult.mNeckline?.toStringAsFixed(0)}) has not broken yet. '
          'Hold and watch for a close below the neckline to confirm SELL.';
    }
    // W forming — not yet confirmed
    else if (isW && !patternConfirmed) {
      signal = SignalType.hold;
      reason = 'W-pattern is forming near support but neckline '
          '(₹${patternResult.wNeckline?.toStringAsFixed(0)}) has not broken yet. '
          'Hold and watch for a close above the neckline to confirm BUY.';
    }
    // Fallback to S&R + volume logic (no pattern detected)
    else if (nearSupport && volumeConfirmed && trend != TrendDirection.downtrend) {
      signal = SignalType.buy;
      reason = 'Price bouncing from support with volume surge ${volumeRatio.toStringAsFixed(1)}×. '
          '${trend == TrendDirection.uptrend ? "Uptrend intact. " : ""}'
          'No M/W pattern detected yet — S&R signal only.';
    } else if (nearResistance && volumeConfirmed && trend == TrendDirection.downtrend) {
      signal = SignalType.sell;
      reason = 'Price at resistance with volume spike in a downtrend. '
          'No M-pattern confirmed yet but conditions are bearish.';
    } else {
      signal = SignalType.hold;
      reason = trend == TrendDirection.sideways
          ? 'Sideways market — no clear M or W pattern. Wait for a setup.'
          : trend == TrendDirection.uptrend
              ? 'Uptrend in place but no W-pattern confirmation yet. Stay in existing positions.'
              : 'Downtrend active but no confirmed M-pattern. Avoid new buys, protect capital.';
    }

    return SignalResult(
      signal: signal,
      reason: reason,
      score: score,
      volumeRatio: volumeRatio,
      weekPositionPercent: (wkPos * 100).roundToDouble(),
      nearSupport: nearSupport,
      nearResistance: nearResistance,
      volumeConfirmed: volumeConfirmed,
      trend: trend,
      patternResult: patternResult,
      confirmations: confirmations,
      warnings: warnings,
    );
  }
}
