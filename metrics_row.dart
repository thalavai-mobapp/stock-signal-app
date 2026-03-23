import 'package:flutter/material.dart';
import '../models/stock_data.dart';

class MetricsRow extends StatelessWidget {
  final SignalResult result;
  const MetricsRow({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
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
            'ANALYSIS METRICS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _metricCell(
                  'S&R Score',
                  '${result.score}/100',
                  result.score >= 65
                      ? 'Strong setup'
                      : result.score >= 45
                          ? 'Moderate'
                          : 'Weak',
                  result.score >= 65
                      ? const Color(0xFF27500A)
                      : result.score >= 45
                          ? const Color(0xFF633806)
                          : const Color(0xFF791F1F),
                  result.score >= 65
                      ? const Color(0xFFEAF3DE)
                      : result.score >= 45
                          ? const Color(0xFFFAEEDA)
                          : const Color(0xFFFCEBEB),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metricCell(
                  'Volume ratio',
                  '${result.volumeRatio.toStringAsFixed(2)}×',
                  result.volumeConfirmed ? 'Surge confirmed' : 'Below avg',
                  result.volumeConfirmed
                      ? const Color(0xFF27500A)
                      : const Color(0xFF633806),
                  result.volumeConfirmed
                      ? const Color(0xFFEAF3DE)
                      : const Color(0xFFFAEEDA),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _metricCell(
                  '52-week pos.',
                  '${result.weekPositionPercent.toStringAsFixed(0)}%',
                  result.weekPositionPercent > 70
                      ? 'Near highs'
                      : result.weekPositionPercent < 30
                          ? 'Near lows'
                          : 'Mid-range',
                  result.weekPositionPercent > 70
                      ? const Color(0xFF633806)
                      : result.weekPositionPercent < 30
                          ? const Color(0xFF27500A)
                          : const Color(0xFF3C3489),
                  result.weekPositionPercent > 70
                      ? const Color(0xFFFAEEDA)
                      : result.weekPositionPercent < 30
                          ? const Color(0xFFEAF3DE)
                          : const Color(0xFFEEEDFE),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metricCell(
                  'Zone',
                  result.nearSupport
                      ? 'Support'
                      : result.nearResistance
                          ? 'Resistance'
                          : 'Neutral',
                  result.nearSupport
                      ? 'Buy zone'
                      : result.nearResistance
                          ? 'Sell zone'
                          : 'Between levels',
                  result.nearSupport
                      ? const Color(0xFF27500A)
                      : result.nearResistance
                          ? const Color(0xFF791F1F)
                          : Colors.grey[700]!,
                  result.nearSupport
                      ? const Color(0xFFEAF3DE)
                      : result.nearResistance
                          ? const Color(0xFFFCEBEB)
                          : const Color(0xFFF1EFE8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricCell(String label, String value, String tag, Color tagText, Color tagBg) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F4F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: Colors.grey, letterSpacing: 0.3)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: tagBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(tag,
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w500, color: tagText)),
          ),
        ],
      ),
    );
  }
}
