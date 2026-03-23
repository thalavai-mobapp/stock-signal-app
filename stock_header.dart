import 'package:flutter/material.dart';
import '../models/stock_data.dart';

class StockHeader extends StatelessWidget {
  final StockData stock;
  const StockHeader({super.key, required this.stock});

  @override
  Widget build(BuildContext context) {
    final isPos = stock.isPositive;
    final changeColor = isPos ? const Color(0xFF27500A) : const Color(0xFF791F1F);
    final changeBg = isPos ? const Color(0xFFEAF3DE) : const Color(0xFFFCEBEB);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                stock.shortName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  stock.symbol,
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${stock.currentPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: changeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${isPos ? '+' : ''}${stock.change.toStringAsFixed(2)} '
                  '(${stock.changePercent.toStringAsFixed(2)}%)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: changeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Key metrics row
          Row(
            children: [
              _stat('Open', '₹${stock.open.toStringAsFixed(2)}'),
              _divider(),
              _stat('High', '₹${stock.high.toStringAsFixed(2)}'),
              _divider(),
              _stat('Low', '₹${stock.low.toStringAsFixed(2)}'),
              _divider(),
              _stat('Vol', _formatVolume(stock.volume)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _stat('52W H', '₹${stock.fiftyTwoWeekHigh.toStringAsFixed(0)}'),
              _divider(),
              _stat('52W L', '₹${stock.fiftyTwoWeekLow.toStringAsFixed(0)}'),
              _divider(),
              _stat('Avg Vol', _formatVolume(stock.averageVolume)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 10, color: Colors.white38)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );

  Widget _divider() => Container(
        width: 0.5,
        height: 28,
        color: Colors.white12,
        margin: const EdgeInsets.only(right: 8),
      );

  String _formatVolume(double v) {
    if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(1)}Cr';
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}
