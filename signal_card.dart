import 'package:flutter/material.dart';
import '../models/stock_data.dart';

class SignalCard extends StatelessWidget {
  final SignalResult result;
  final StockData stock;
  const SignalCard({super.key, required this.result, required this.stock});

  @override
  Widget build(BuildContext context) {
    final cfg = _config(result.signal);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cfg.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cfg.iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(cfg.icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Signal',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: cfg.labelColor,
                          letterSpacing: 0.5)),
                  Text(
                    '${cfg.label} — ${stock.symbol}',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: cfg.titleColor),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            result.reason,
            style: TextStyle(
                fontSize: 13, color: cfg.labelColor, height: 1.5),
          ),
        ],
      ),
    );
  }

  _SignalConfig _config(SignalType type) {
    switch (type) {
      case SignalType.buy:
        return _SignalConfig(
          bg: const Color(0xFFEAF3DE),
          border: const Color(0xFF639922),
          iconBg: const Color(0xFF3B6D11),
          icon: Icons.arrow_upward_rounded,
          label: 'BUY',
          titleColor: const Color(0xFF27500A),
          labelColor: const Color(0xFF3B6D11),
        );
      case SignalType.sell:
        return _SignalConfig(
          bg: const Color(0xFFFCEBEB),
          border: const Color(0xFFA32D2D),
          iconBg: const Color(0xFFA32D2D),
          icon: Icons.arrow_downward_rounded,
          label: 'SELL',
          titleColor: const Color(0xFF501313),
          labelColor: const Color(0xFF791F1F),
        );
      case SignalType.hold:
        return _SignalConfig(
          bg: const Color(0xFFFAEEDA),
          border: const Color(0xFFBA7517),
          iconBg: const Color(0xFFBA7517),
          icon: Icons.pause_rounded,
          label: 'HOLD',
          titleColor: const Color(0xFF633806),
          labelColor: const Color(0xFF854F0B),
        );
    }
  }
}

class _SignalConfig {
  final Color bg, border, iconBg, titleColor, labelColor;
  final IconData icon;
  final String label;
  const _SignalConfig({
    required this.bg,
    required this.border,
    required this.iconBg,
    required this.icon,
    required this.label,
    required this.titleColor,
    required this.labelColor,
  });
}
