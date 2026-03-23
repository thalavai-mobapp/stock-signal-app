/// A single OHLCV candle (daily bar)
class Candle {
  final DateTime date;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  const Candle({
    required this.date,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });
}

/// Auto-detected trend direction from recent candle data
enum TrendDirection { uptrend, downtrend, sideways }

/// Which chart pattern was detected
enum PatternType { mPattern, wPattern, none }

/// Result of M / W pattern detection
class PatternResult {
  final PatternType pattern;

  // M-pattern fields (SELL setup — double top)
  final double? mPeak1;
  final double? mPeak2;
  final double? mNeckline;    // low between the two peaks
  final bool mNecklineBroken; // current price broke below → confirmed SELL

  // W-pattern fields (BUY setup — double bottom)
  final double? wTrough1;
  final double? wTrough2;
  final double? wNeckline;    // high between the two troughs
  final bool wNecklineBroken; // current price broke above → confirmed BUY

  final String description;

  const PatternResult({
    required this.pattern,
    this.mPeak1,
    this.mPeak2,
    this.mNeckline,
    this.mNecklineBroken = false,
    this.wTrough1,
    this.wTrough2,
    this.wNeckline,
    this.wNecklineBroken = false,
    required this.description,
  });

  bool get isConfirmed =>
      (pattern == PatternType.mPattern && mNecklineBroken) ||
      (pattern == PatternType.wPattern && wNecklineBroken);
}

class StockData {
  final String symbol;
  final String shortName;
  final double currentPrice;
  final double open;
  final double high;
  final double low;
  final double previousClose;
  final double volume;
  final double averageVolume;
  final double fiftyTwoWeekHigh;
  final double fiftyTwoWeekLow;
  final double changePercent;
  final double change;

  /// Historical daily candles (populated by fetchHistory)
  final List<Candle> candles;

  /// Auto-detected trend from candle data
  final TrendDirection trend;

  StockData({
    required this.symbol,
    required this.shortName,
    required this.currentPrice,
    required this.open,
    required this.high,
    required this.low,
    required this.previousClose,
    required this.volume,
    required this.averageVolume,
    required this.fiftyTwoWeekHigh,
    required this.fiftyTwoWeekLow,
    required this.changePercent,
    required this.change,
    this.candles = const [],
    this.trend = TrendDirection.sideways,
  });

  StockData copyWith({List<Candle>? candles, TrendDirection? trend}) =>
      StockData(
        symbol: symbol,
        shortName: shortName,
        currentPrice: currentPrice,
        open: open,
        high: high,
        low: low,
        previousClose: previousClose,
        volume: volume,
        averageVolume: averageVolume,
        fiftyTwoWeekHigh: fiftyTwoWeekHigh,
        fiftyTwoWeekLow: fiftyTwoWeekLow,
        changePercent: changePercent,
        change: change,
        candles: candles ?? this.candles,
        trend: trend ?? this.trend,
      );

  factory StockData.fromYahooJson(Map<String, dynamic> json) {
    final result = json['quoteSummary']['result'][0];
    final price = result['price'];

    double safe(dynamic val, [double fallback = 0.0]) {
      if (val == null) return fallback;
      if (val is Map) return (val['raw'] ?? fallback).toDouble();
      return (val as num).toDouble();
    }

    return StockData(
      symbol: price['symbol'] ?? '',
      shortName: price['shortName'] ?? price['symbol'] ?? '',
      currentPrice: safe(price['regularMarketPrice']),
      open: safe(price['regularMarketOpen']),
      high: safe(price['regularMarketDayHigh']),
      low: safe(price['regularMarketDayLow']),
      previousClose: safe(price['regularMarketPreviousClose']),
      volume: safe(price['regularMarketVolume']),
      averageVolume: safe(price['averageDailyVolume10Day']),
      fiftyTwoWeekHigh: safe(price['fiftyTwoWeekHigh']),
      fiftyTwoWeekLow: safe(price['fiftyTwoWeekLow']),
      changePercent: safe(price['regularMarketChangePercent']) * 100,
      change: safe(price['regularMarketChange']),
    );
  }

  bool get isPositive => change >= 0;
}

/// Full signal result from the combined S&R + Trend + Pattern engine
class SignalResult {
  final SignalType signal;
  final String reason;
  final int score;
  final double volumeRatio;
  final double weekPositionPercent;
  final bool nearSupport;
  final bool nearResistance;
  final bool volumeConfirmed;
  final TrendDirection trend;
  final PatternResult patternResult;
  final List<String> confirmations;
  final List<String> warnings;

  SignalResult({
    required this.signal,
    required this.reason,
    required this.score,
    required this.volumeRatio,
    required this.weekPositionPercent,
    required this.nearSupport,
    required this.nearResistance,
    required this.volumeConfirmed,
    required this.trend,
    required this.patternResult,
    this.confirmations = const [],
    this.warnings = const [],
  });
}

enum SignalType { buy, hold, sell }
