import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/stock_data.dart';
import '../services/yahoo_finance_service.dart';
import '../services/sr_engine.dart';
import '../widgets/signal_card.dart';
import '../widgets/metrics_row.dart';
import '../widgets/sr_price_bar.dart';
import '../widgets/stock_header.dart';
import '../widgets/trend_badge.dart';
import '../widgets/pattern_card.dart';
import '../widgets/confirmations_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = YahooFinanceService();

  final _symbolCtrl = TextEditingController(text: 'RELIANCE');
  final _s1Ctrl = TextEditingController();
  final _s2Ctrl = TextEditingController();
  final _r1Ctrl = TextEditingController();
  final _r2Ctrl = TextEditingController();

  StockData? _stock;
  SignalResult? _signal;
  bool _loading = false;
  String? _error;
  bool _dataLoaded = false;

  @override
  void dispose() {
    _symbolCtrl.dispose();
    _s1Ctrl.dispose();
    _s2Ctrl.dispose();
    _r1Ctrl.dispose();
    _r2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _fetchStock() async {
    final sym = _symbolCtrl.text.trim();
    if (sym.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
      _signal = null;
      _dataLoaded = false;
    });

    final cached = StockCache.get(sym);
    if (cached != null && cached.candles.isNotEmpty) {
      setState(() {
        _stock = cached;
        _loading = false;
        _dataLoaded = true;
      });
      return;
    }

    try {
      // fetchFull = quote + 90 days of candles + trend detection
      final data = await _service.fetchFull(sym);
      StockCache.set(sym, data);
      setState(() {
        _stock = data;
        _loading = false;
        _dataLoaded = true;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _analyze() {
    if (_stock == null) return;

    final s1 = double.tryParse(_s1Ctrl.text) ?? 0;
    final s2 = double.tryParse(_s2Ctrl.text) ?? 0;
    final r1 = double.tryParse(_r1Ctrl.text) ?? 0;
    final r2 = double.tryParse(_r2Ctrl.text) ?? 0;

    if (s1 == 0 && s2 == 0 && r1 == 0 && r2 == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least one support or resistance level'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final result = SREngine.analyze(
      stock: _stock!,
      supports: [s1, s2],
      resistances: [r1, r2],
    );

    setState(() => _signal = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A12),
        foregroundColor: Colors.white,
        title: const Text(
          'StockSignal',
          style: TextStyle(fontWeight: FontWeight.w500, letterSpacing: -0.3),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1B8C5A),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'S&R + M/W Engine',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF9FE1CB),
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 10),
          children: [
            // ── Stock search ──────────────────────────────────────────────
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('NSE / BSE Stock'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _symbolCtrl,
                          textCapitalization: TextCapitalization.characters,
                          onSubmitted: (_) => _fetchStock(),
                          decoration: _inputDecoration('e.g. RELIANCE or TCS.NS'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _loading ? null : _fetchStock,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0A0A12),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Fetch'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: YahooFinanceService.popularNSE
                        .take(8)
                        .map((s) => _chip(s))
                        .toList(),
                  ),
                ],
              ),
            ),

            // ── Error ─────────────────────────────────────────────────────
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCEBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFA32D2D), width: 0.5),
                  ),
                  child: Text(_error!,
                      style: const TextStyle(
                          color: Color(0xFF501313), fontSize: 13)),
                ),
              ),

            // ── Live stock header ─────────────────────────────────────────
            if (_stock != null) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: StockHeader(stock: _stock!),
              ),

              // ── Auto-detected Trend ─────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    const Text(
                      'Auto-detected trend:  ',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    TrendBadge(trend: _stock!.trend),
                    const SizedBox(width: 8),
                    Text(
                      '(${_stock!.candles.length} sessions)',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],

            // ── S&R level inputs ──────────────────────────────────────────
            if (_dataLoaded) ...[
              const SizedBox(height: 4),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Support & Resistance levels (₹)'),
                    const SizedBox(height: 4),
                    Text(
                      'Enter levels from your chart. '
                      'Trend + M/W patterns are auto-detected from API data.',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _labeledInput('Support 1', _s1Ctrl)),
                        const SizedBox(width: 10),
                        Expanded(child: _labeledInput('Support 2', _s2Ctrl)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                            child: _labeledInput('Resistance 1', _r1Ctrl)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _labeledInput('Resistance 2', _r2Ctrl)),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Analyze button ──────────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _analyze,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0A0A12),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Analyze & Get Signal',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ],

            // ── Signal results ─────────────────────────────────────────────
            if (_signal != null && _stock != null) ...[
              // Main BUY/HOLD/SELL card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SignalCard(result: _signal!, stock: _stock!),
              ),
              const SizedBox(height: 8),

              // M or W Pattern card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: PatternCard(
                  result: _signal!.patternResult,
                  currentPrice: _stock!.currentPrice,
                ),
              ),
              const SizedBox(height: 8),

              // Score metrics
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: MetricsRow(result: _signal!),
              ),
              const SizedBox(height: 8),

              // Confirmations & Warnings
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ConfirmationsWidget(
                  confirmations: _signal!.confirmations,
                  warnings: _signal!.warnings,
                ),
              ),
              const SizedBox(height: 8),

              // Price bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SRPriceBar(
                  stock: _stock!,
                  s1: double.tryParse(_s1Ctrl.text) ?? 0,
                  r1: double.tryParse(_r1Ctrl.text) ?? 0,
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Disclaimer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAEEDA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFBA7517), width: 0.5),
                ),
                child: const Text(
                  'Prototype: Yahoo Finance data (~15 min delayed). '
                  'Trend & M/W patterns from 90 days of daily candles. '
                  'Not for real trading. Switch to Zerodha Kite for production.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF633806)),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
        ),
        child: child,
      );

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
          color: Colors.grey,
        ),
      );

  Widget _chip(String symbol) => GestureDetector(
        onTap: () {
          _symbolCtrl.text = symbol;
          _fetchStock();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4F0),
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: Colors.black.withOpacity(0.1), width: 0.5),
          ),
          child: Text(symbol,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w500)),
        ),
      );

  Widget _labeledInput(String label, TextEditingController ctrl) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          TextField(
            controller: ctrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
            ],
            decoration: _inputDecoration('0.00'),
          ),
        ],
      );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
        filled: true,
        fillColor: const Color(0xFFF4F4F0),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: Colors.black.withOpacity(0.12), width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: Colors.black.withOpacity(0.12), width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              const BorderSide(color: Color(0xFF1B8C5A), width: 1),
        ),
      );
}
