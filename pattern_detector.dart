import '../models/stock_data.dart';

/// Detects M-pattern (double top → SELL) and W-pattern (double bottom → BUY)
/// from historical candle data.
///
/// ─── M-Pattern (Double Top) — SELL ─────────────────────────────────────
///   Shape:  Price  /\    /\
///                 /  \  /  \
///                     \/
///                   neckline
///
///   Rules:
///   1. Find two peaks (swing highs) within 3% of each other
///   2. A trough (neckline) exists between them
///   3. CONFIRMED when current price breaks BELOW the neckline
///   4. Only valid in a downtrend or at resistance in an uptrend
///
/// ─── W-Pattern (Double Bottom) — BUY ───────────────────────────────────
///   Shape:  \    /\    /
///            \  /  \  /
///             \/    \/
///           neckline high
///
///   Rules:
///   1. Find two troughs (swing lows) within 3% of each other
///   2. A peak (neckline) exists between them
///   3. CONFIRMED when current price breaks ABOVE the neckline
///   4. Only valid in an uptrend or at support in a downtrend
class PatternDetector {
  /// How close two peaks/troughs must be to qualify as a double top/bottom (3%)
  static const double _symmetryThreshold = 0.03;

  /// Minimum candles between first and second peak/trough
  static const int _minGap = 5;

  /// Window of candles on each side to qualify as a local extreme
  static const int _swingWindow = 3;

  static PatternResult detect({
    required List<Candle> candles,
    required double currentPrice,
    required TrendDirection trend,
  }) {
    if (candles.length < 20) {
      return const PatternResult(
        pattern: PatternType.none,
        description: 'Insufficient candle data for pattern detection.',
      );
    }

    // Use last 60 candles for pattern search
    final window = candles.length > 60
        ? candles.sublist(candles.length - 60)
        : candles;

    // Try M-pattern first (more relevant in uptrend or at resistance)
    final m = _detectM(window, currentPrice);
    if (m != null) return m;

    // Try W-pattern (more relevant in downtrend or at support)
    final w = _detectW(window, currentPrice);
    if (w != null) return w;

    return const PatternResult(
      pattern: PatternType.none,
      description: 'No M or W pattern detected in recent price action.',
    );
  }

  // ─── M-Pattern Detection ──────────────────────────────────────────────

  static PatternResult? _detectM(List<Candle> candles, double currentPrice) {
    final peaks = _findPeaks(candles);
    if (peaks.length < 2) return null;

    // Check last few peak pairs (most recent first)
    for (int i = peaks.length - 1; i >= 1; i--) {
      final p2 = peaks[i];
      for (int j = i - 1; j >= 0; j--) {
        final p1 = peaks[j];

        // Ensure gap between peaks is meaningful
        if (p2.index - p1.index < _minGap) continue;

        // Two peaks must be within 3% of each other
        final similarity = (p1.price - p2.price).abs() / p1.price;
        if (similarity > _symmetryThreshold) continue;

        // Find the neckline: the lowest point BETWEEN the two peaks
        double neckline = double.infinity;
        for (int k = p1.index + 1; k < p2.index; k++) {
          if (candles[k].low < neckline) neckline = candles[k].low;
        }
        if (neckline == double.infinity) continue;

        // CONFIRMATION: current price breaks below the neckline
        final broken = currentPrice < neckline;

        return PatternResult(
          pattern: PatternType.mPattern,
          mPeak1: p1.price,
          mPeak2: p2.price,
          mNeckline: neckline,
          mNecklineBroken: broken,
          description: broken
              ? 'M-pattern (double top) CONFIRMED — price has broken below '
                'the neckline (₹${neckline.toStringAsFixed(1)}). '
                'Strong SELL signal. Downside target ≈ '
                '₹${(neckline - (p1.price - neckline)).toStringAsFixed(0)}.'
              : 'M-pattern forming — two peaks near ₹${p1.price.toStringAsFixed(0)} '
                'and ₹${p2.price.toStringAsFixed(0)}. '
                'Watching for neckline break below ₹${neckline.toStringAsFixed(0)}.',
        );
      }
    }
    return null;
  }

  // ─── W-Pattern Detection ──────────────────────────────────────────────

  static PatternResult? _detectW(List<Candle> candles, double currentPrice) {
    final troughs = _findTroughs(candles);
    if (troughs.length < 2) return null;

    for (int i = troughs.length - 1; i >= 1; i--) {
      final t2 = troughs[i];
      for (int j = i - 1; j >= 0; j--) {
        final t1 = troughs[j];

        if (t2.index - t1.index < _minGap) continue;

        // Two troughs within 3% of each other
        final similarity = (t1.price - t2.price).abs() / t1.price;
        if (similarity > _symmetryThreshold) continue;

        // Find the neckline: the highest point BETWEEN the two troughs
        double neckline = double.negativeInfinity;
        for (int k = t1.index + 1; k < t2.index; k++) {
          if (candles[k].high > neckline) neckline = candles[k].high;
        }
        if (neckline == double.negativeInfinity) continue;

        // CONFIRMATION: current price breaks above the neckline
        final broken = currentPrice > neckline;

        return PatternResult(
          pattern: PatternType.wPattern,
          wTrough1: t1.price,
          wTrough2: t2.price,
          wNeckline: neckline,
          wNecklineBroken: broken,
          description: broken
              ? 'W-pattern (double bottom) CONFIRMED — price has broken above '
                'the neckline (₹${neckline.toStringAsFixed(1)}). '
                'Strong BUY signal. Upside target ≈ '
                '₹${(neckline + (neckline - t1.price)).toStringAsFixed(0)}.'
              : 'W-pattern forming — two troughs near ₹${t1.price.toStringAsFixed(0)} '
                'and ₹${t2.price.toStringAsFixed(0)}. '
                'Watching for neckline break above ₹${neckline.toStringAsFixed(0)}.',
        );
      }
    }
    return null;
  }

  // ─── Swing Extremes ───────────────────────────────────────────────────

  static List<_Extreme> _findPeaks(List<Candle> candles) {
    final peaks = <_Extreme>[];
    for (int i = _swingWindow; i < candles.length - _swingWindow; i++) {
      final h = candles[i].high;
      bool isPeak = true;
      for (int j = i - _swingWindow; j <= i + _swingWindow; j++) {
        if (j != i && candles[j].high >= h) {
          isPeak = false;
          break;
        }
      }
      if (isPeak) peaks.add(_Extreme(index: i, price: h));
    }
    return peaks;
  }

  static List<_Extreme> _findTroughs(List<Candle> candles) {
    final troughs = <_Extreme>[];
    for (int i = _swingWindow; i < candles.length - _swingWindow; i++) {
      final l = candles[i].low;
      bool isTrough = true;
      for (int j = i - _swingWindow; j <= i + _swingWindow; j++) {
        if (j != i && candles[j].low <= l) {
          isTrough = false;
          break;
        }
      }
      if (isTrough) troughs.add(_Extreme(index: i, price: l));
    }
    return troughs;
  }
}

class _Extreme {
  final int index;
  final double price;
  const _Extreme({required this.index, required this.price});
}
