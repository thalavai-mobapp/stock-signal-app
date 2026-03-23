import '../models/stock_data.dart';

/// Detects trend direction from a list of daily candles.
///
/// Algorithm:
///   1. Find swing highs and swing lows over the last 40 candles
///      (a swing high = local max over ±3 candles; swing low = local min)
///   2. Uptrend   → last 2 swing highs are Higher Highs AND last 2 swing lows are Higher Lows
///   3. Downtrend → last 2 swing highs are Lower Highs AND last 2 swing lows are Lower Lows
///   4. Sideways  → mixed or insufficient swings
///
/// We also confirm with a simple 20-period EMA slope as a secondary signal.
class TrendDetector {
  static const int _lookback = 40;
  static const int _swingWindow = 3; // candles each side to qualify as a swing

  static TrendDirection detect(List<Candle> candles) {
    if (candles.length < 15) return TrendDirection.sideways;

    final recent = candles.length > _lookback
        ? candles.sublist(candles.length - _lookback)
        : candles;

    final swingHighs = _swingHighs(recent);
    final swingLows = _swingLows(recent);

    final emaSlope = _emaSlope(recent, 20);

    // Need at least 2 swing highs and 2 swing lows to confirm a trend
    if (swingHighs.length >= 2 && swingLows.length >= 2) {
      final lastTwoHighs = swingHighs.sublist(swingHighs.length - 2);
      final lastTwoLows = swingLows.sublist(swingLows.length - 2);

      final higherHighs = lastTwoHighs[1] > lastTwoHighs[0];
      final higherLows = lastTwoLows[1] > lastTwoLows[0];
      final lowerHighs = lastTwoHighs[1] < lastTwoHighs[0];
      final lowerLows = lastTwoLows[1] < lastTwoLows[0];

      if (higherHighs && higherLows && emaSlope >= 0) {
        return TrendDirection.uptrend;
      }
      if (lowerHighs && lowerLows && emaSlope <= 0) {
        return TrendDirection.downtrend;
      }
    }

    // Fallback: use EMA slope alone if swings are mixed
    if (emaSlope > 0.003) return TrendDirection.uptrend;
    if (emaSlope < -0.003) return TrendDirection.downtrend;
    return TrendDirection.sideways;
  }

  /// Extract swing high prices from candle list
  static List<double> _swingHighs(List<Candle> candles) {
    final highs = <double>[];
    for (int i = _swingWindow; i < candles.length - _swingWindow; i++) {
      final h = candles[i].high;
      bool isSwing = true;
      for (int j = i - _swingWindow; j <= i + _swingWindow; j++) {
        if (j != i && candles[j].high >= h) {
          isSwing = false;
          break;
        }
      }
      if (isSwing) highs.add(h);
    }
    return highs;
  }

  /// Extract swing low prices from candle list
  static List<double> _swingLows(List<Candle> candles) {
    final lows = <double>[];
    for (int i = _swingWindow; i < candles.length - _swingWindow; i++) {
      final l = candles[i].low;
      bool isSwing = true;
      for (int j = i - _swingWindow; j <= i + _swingWindow; j++) {
        if (j != i && candles[j].low <= l) {
          isSwing = false;
          break;
        }
      }
      if (isSwing) lows.add(l);
    }
    return lows;
  }

  /// 20-period EMA slope: (current EMA - EMA 5 bars ago) / EMA 5 bars ago
  static double _emaSlope(List<Candle> candles, int period) {
    if (candles.length < period + 5) return 0.0;

    final closes = candles.map((c) => c.close).toList();
    final k = 2.0 / (period + 1);
    double ema = closes[0];

    final List<double> emaValues = [ema];
    for (int i = 1; i < closes.length; i++) {
      ema = closes[i] * k + ema * (1 - k);
      emaValues.add(ema);
    }

    final current = emaValues.last;
    final past = emaValues[emaValues.length - 6];
    return past > 0 ? (current - past) / past : 0.0;
  }
}
