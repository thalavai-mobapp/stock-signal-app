import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/stock_data.dart';
import 'trend_detector.dart';

/// Yahoo Finance API service for NSE/BSE stock data.
///
/// NSE symbols: append ".NS"  e.g. "RELIANCE.NS"
/// BSE symbols: append ".BO"  e.g. "RELIANCE.BO"
///
/// NOTE: For PROTOTYPING only. Switch to Zerodha Kite Connect for production.
class YahooFinanceService {
  static const String _quoteUrl =
      'https://query1.finance.yahoo.com/v8/finance/quoteSummary';
  static const String _histUrl =
      'https://query1.finance.yahoo.com/v8/finance/chart';
  static const String _quoteFallback =
      'https://query2.finance.yahoo.com/v8/finance/quoteSummary';
  static const String _histFallback =
      'https://query2.finance.yahoo.com/v8/finance/chart';

  static const List<String> popularNSE = [
    'RELIANCE', 'TCS', 'INFY', 'HDFCBANK',
    'ICICIBANK', 'KOTAKBANK', 'LT', 'WIPRO',
    'BAJFINANCE', 'SBIN', 'AXISBANK', 'HINDUNILVR',
    'ITC', 'ASIANPAINT', 'MARUTI',
  ];

  /// Fetch quote + historical candles + detect trend in one call.
  /// Returns a fully populated [StockData] with [candles] and [trend].
  Future<StockData> fetchFull(String rawSymbol) async {
    final symbol = _normalize(rawSymbol);

    // Run both requests in parallel
    final results = await Future.wait([
      _fetchQuote(symbol),
      _fetchHistory(symbol),
    ]);

    StockData stock = results[0] as StockData;
    final candles = results[1] as List<Candle>;

    if (candles.isNotEmpty) {
      final trend = TrendDetector.detect(candles);
      stock = stock.copyWith(candles: candles, trend: trend);
    }

    return stock;
  }

  // ─── Quote (current price + meta) ────────────────────────────────────────

  Future<StockData> _fetchQuote(String symbol) async {
    final modules = 'price,defaultKeyStatistics,summaryDetail';
    final uri = Uri.parse('$_quoteUrl/$symbol?modules=$modules');

    http.Response res;
    try {
      res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 10));
    } catch (_) {
      final fallback = Uri.parse('$_quoteFallback/$symbol?modules=$modules');
      res = await http.get(fallback, headers: _headers()).timeout(const Duration(seconds: 10));
    }

    if (res.statusCode != 200) {
      throw Exception(
        'Yahoo Finance returned ${res.statusCode} for $symbol.\n'
        'Symbol may be wrong or API is rate-limited. Try again shortly.',
      );
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final error = json['quoteSummary']?['error'];
    if (error != null) {
      throw Exception('Symbol not found: $symbol. Try RELIANCE.NS or TCS.NS');
    }

    final result = json['quoteSummary']?['result'];
    if (result == null || (result as List).isEmpty) {
      throw Exception('No data returned for $symbol');
    }

    return StockData.fromYahooJson(json);
  }

  // ─── Historical OHLCV candles (v8 chart endpoint) ────────────────────────
  //
  // We fetch 90 days of daily candles — enough to reliably detect:
  //   • Uptrend / downtrend (20-candle swing analysis)
  //   • M-pattern (double top over last 60 candles)
  //   • W-pattern (double bottom over last 60 candles)

  Future<List<Candle>> _fetchHistory(String symbol) async {
    // range=3mo, interval=1d → ~65 trading sessions
    final uri = Uri.parse(
      '$_histUrl/$symbol?range=3mo&interval=1d&includeAdjustedClose=false',
    );

    http.Response res;
    try {
      res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    } catch (_) {
      final fallback = Uri.parse(
        '$_histFallback/$symbol?range=3mo&interval=1d&includeAdjustedClose=false',
      );
      res = await http.get(fallback, headers: _headers()).timeout(const Duration(seconds: 12));
    }

    if (res.statusCode != 200) return [];

    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final chart = json['chart'];
      final chartResult = chart?['result'];
      if (chartResult == null || (chartResult as List).isEmpty) return [];

      final data = chartResult[0] as Map<String, dynamic>;
      final timestamps = (data['timestamp'] as List).cast<int>();
      final indicators = data['indicators'];
      final quote = (indicators['quote'] as List)[0] as Map<String, dynamic>;

      final opens = (quote['open'] as List).map((v) => (v ?? 0.0).toDouble()).toList();
      final highs = (quote['high'] as List).map((v) => (v ?? 0.0).toDouble()).toList();
      final lows = (quote['low'] as List).map((v) => (v ?? 0.0).toDouble()).toList();
      final closes = (quote['close'] as List).map((v) => (v ?? 0.0).toDouble()).toList();
      final volumes = (quote['volume'] as List).map((v) => (v ?? 0).toDouble()).toList();

      final candles = <Candle>[];
      for (int i = 0; i < timestamps.length; i++) {
        if (closes[i] == 0.0) continue; // skip bad candles
        candles.add(Candle(
          date: DateTime.fromMillisecondsSinceEpoch(timestamps[i] * 1000),
          open: opens[i],
          high: highs[i],
          low: lows[i],
          close: closes[i],
          volume: volumes[i],
        ));
      }

      return candles;
    } catch (_) {
      return [];
    }
  }

  String _normalize(String raw) {
    final upper = raw.trim().toUpperCase();
    if (upper.endsWith('.NS') || upper.endsWith('.BO')) return upper;
    return '$upper.NS';
  }

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'User-Agent':
            'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
        'Accept': 'application/json',
      };
}

/// Simple 30-second in-memory cache
class StockCache {
  static final Map<String, _CacheEntry> _cache = {};
  static const Duration _ttl = Duration(seconds: 30);

  static StockData? get(String symbol) {
    final entry = _cache[symbol.toUpperCase()];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.timestamp) > _ttl) {
      _cache.remove(symbol.toUpperCase());
      return null;
    }
    return entry.data;
  }

  static void set(String symbol, StockData data) {
    _cache[symbol.toUpperCase()] = _CacheEntry(data, DateTime.now());
  }
}

class _CacheEntry {
  final StockData data;
  final DateTime timestamp;
  _CacheEntry(this.data, this.timestamp);
}
