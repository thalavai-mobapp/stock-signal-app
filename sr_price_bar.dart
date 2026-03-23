import 'package:flutter/material.dart';
import '../models/stock_data.dart';

class SRPriceBar extends StatelessWidget {
  final StockData stock;
  final double s1;
  final double r1;

  const SRPriceBar({
    super.key,
    required this.stock,
    required this.s1,
    required this.r1,
  });

  @override
  Widget build(BuildContext context) {
    final low = stock.fiftyTwoWeekLow;
    final high = stock.fiftyTwoWeekHigh;
    final range = (high - low).abs();
    final price = stock.currentPrice;

    double pct(double val) =>
        range > 0 ? ((val - low) / range).clamp(0.0, 1.0) : 0.5;

    final pricePct = pct(price);
    final s1Pct = s1 > 0 ? pct(s1) : -1.0;
    final r1Pct = r1 > 0 ? pct(r1) : -1.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PRICE vs S&R LEVELS',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
                letterSpacing: 0.5),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (ctx, constraints) {
              final w = constraints.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Track
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E2DA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  // Fill
                  Container(
                    height: 8,
                    width: w * pricePct,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFA32D2D),
                          const Color(0xFFBA7517),
                          const Color(0xFF639922),
                        ],
                        stops: const [0, 0.5, 1],
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  // Support marker
                  if (s1Pct >= 0)
                    Positioned(
                      left: w * s1Pct - 1,
                      top: -20,
                      child: Column(
                        children: [
                          Text('S1',
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF3B6D11),
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Container(width: 2, height: 28, color: const Color(0xFF639922).withOpacity(0.6)),
                        ],
                      ),
                    ),
                  // Resistance marker
                  if (r1Pct >= 0)
                    Positioned(
                      left: w * r1Pct - 1,
                      top: -20,
                      child: Column(
                        children: [
                          Text('R1',
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFFA32D2D),
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Container(width: 2, height: 28, color: const Color(0xFFA32D2D).withOpacity(0.6)),
                        ],
                      ),
                    ),
                  // Price thumb
                  Positioned(
                    left: (w * pricePct - 7).clamp(0, w - 14),
                    top: -4,
                    child: Column(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0A0A12),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Price label above thumb
                  Positioned(
                    left: (w * pricePct - 30).clamp(0, w - 60),
                    top: -30,
                    child: Text(
                      '₹${price.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0A0A12)),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('₹${low.toStringAsFixed(0)} (52W Low)',
                  style: const TextStyle(fontSize: 10, color: Colors.grey)),
              Text('₹${high.toStringAsFixed(0)} (52W High)',
                  style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
