import 'package:flutter/material.dart';
import '../models/stock_data.dart';

class TrendBadge extends StatelessWidget {
  final TrendDirection trend;
  const TrendBadge({super.key, required this.trend});

  @override
  Widget build(BuildContext context) {
    final cfg = _config(trend);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cfg.border, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cfg.icon, size: 13, color: cfg.color),
          const SizedBox(width: 5),
          Text(
            cfg.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: cfg.color,
            ),
          ),
        ],
      ),
    );
  }

  _TrendConfig _config(TrendDirection t) {
    switch (t) {
      case TrendDirection.uptrend:
        return _TrendConfig(
          label: 'Uptrend (HH+HL)',
          icon: Icons.trending_up_rounded,
          color: const Color(0xFF27500A),
          bg: const Color(0xFFEAF3DE),
          border: const Color(0xFF639922),
        );
      case TrendDirection.downtrend:
        return _TrendConfig(
          label: 'Downtrend (LH+LL)',
          icon: Icons.trending_down_rounded,
          color: const Color(0xFF791F1F),
          bg: const Color(0xFFFCEBEB),
          border: const Color(0xFFA32D2D),
        );
      case TrendDirection.sideways:
        return _TrendConfig(
          label: 'Sideways',
          icon: Icons.trending_flat_rounded,
          color: const Color(0xFF633806),
          bg: const Color(0xFFFAEEDA),
          border: const Color(0xFFBA7517),
        );
    }
  }
}

class _TrendConfig {
  final String label;
  final IconData icon;
  final Color color, bg, border;
  const _TrendConfig({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.border,
  });
}
