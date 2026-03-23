import 'package:flutter/material.dart';
import '../models/stock_data.dart';

/// Displays detected M-pattern or W-pattern with a mini SVG-style shape,
/// key price levels, and confirmation status.
class PatternCard extends StatelessWidget {
  final PatternResult result;
  final double currentPrice;

  const PatternCard({
    super.key,
    required this.result,
    required this.currentPrice,
  });

  @override
  Widget build(BuildContext context) {
    if (result.pattern == PatternType.none) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
        ),
        child: Row(
          children: [
            Icon(Icons.search_off_rounded, color: Colors.grey[400], size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'No M or W pattern detected in recent 60 sessions.',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      );
    }

    final isM = result.pattern == PatternType.mPattern;
    final confirmed = result.isConfirmed;

    final Color bgColor = confirmed
        ? (isM ? const Color(0xFFFCEBEB) : const Color(0xFFEAF3DE))
        : const Color(0xFFFAEEDA);
    final Color borderColor = confirmed
        ? (isM ? const Color(0xFFA32D2D) : const Color(0xFF639922))
        : const Color(0xFFBA7517);
    final Color titleColor = confirmed
        ? (isM ? const Color(0xFF501313) : const Color(0xFF27500A))
        : const Color(0xFF633806);
    final Color labelColor = confirmed
        ? (isM ? const Color(0xFF791F1F) : const Color(0xFF3B6D11))
        : const Color(0xFF854F0B);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: confirmed ? 1.0 : 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              _patternShape(isM, confirmed),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isM ? 'M-Pattern (Double Top)' : 'W-Pattern (Double Bottom)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _statusBadge(confirmed, isM, labelColor),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isM ? 'SELL setup' : 'BUY setup',
                      style: TextStyle(
                        fontSize: 11,
                        color: labelColor,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Price levels
          if (isM) ...[
            _levelRow('Peak 1', result.mPeak1, labelColor),
            _levelRow('Peak 2', result.mPeak2, labelColor),
            _levelRow('Neckline', result.mNeckline, labelColor, isKey: true),
            _levelRow('Current price', currentPrice, labelColor,
                highlight: confirmed),
          ] else ...[
            _levelRow('Trough 1', result.wTrough1, labelColor),
            _levelRow('Trough 2', result.wTrough2, labelColor),
            _levelRow('Neckline', result.wNeckline, labelColor, isKey: true),
            _levelRow('Current price', currentPrice, labelColor,
                highlight: confirmed),
          ],
          const SizedBox(height: 10),
          // Description
          Text(
            result.description,
            style: TextStyle(
              fontSize: 12,
              color: labelColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _patternShape(bool isM, bool confirmed) {
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: _PatternPainter(
          isM: isM,
          confirmed: confirmed,
        ),
      ),
    );
  }

  Widget _statusBadge(bool confirmed, bool isM, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        confirmed ? 'CONFIRMED' : 'FORMING',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w500,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _levelRow(String label, double? price, Color color,
      {bool isKey = false, bool highlight = false}) {
    if (price == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color.withOpacity(0.7),
                fontWeight: isKey ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            '₹${price.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: isKey || highlight ? FontWeight.w500 : FontWeight.w400,
              color: highlight ? color : color,
              decoration: isKey ? TextDecoration.underline : null,
              decorationColor: color,
            ),
          ),
          if (isKey) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                'neckline',
                style: TextStyle(fontSize: 9, color: color),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Draws the M or W shape as a simple line chart
class _PatternPainter extends CustomPainter {
  final bool isM;
  final bool confirmed;

  _PatternPainter({required this.isM, required this.confirmed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = isM
          ? (confirmed ? const Color(0xFFA32D2D) : const Color(0xFFBA7517))
          : (confirmed ? const Color(0xFF3B6D11) : const Color(0xFF854F0B));

    final path = Path();
    final w = size.width;
    final h = size.height;

    if (isM) {
      // M shape: start low → peak1 → valley → peak2 → break down
      path.moveTo(0, h * 0.7);
      path.lineTo(w * 0.25, h * 0.15);
      path.lineTo(w * 0.5, h * 0.55);
      path.lineTo(w * 0.75, h * 0.15);
      path.lineTo(w, h * 0.75);
      // Neckline (dashed effect via two segments)
      final neckPaint = Paint()
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke
        ..color = paint.color.withOpacity(0.5);
      canvas.drawLine(Offset(w * 0.25, h * 0.55), Offset(w * 0.75, h * 0.55), neckPaint);
    } else {
      // W shape: start high → trough1 → peak → trough2 → break up
      path.moveTo(0, h * 0.3);
      path.lineTo(w * 0.25, h * 0.85);
      path.lineTo(w * 0.5, h * 0.45);
      path.lineTo(w * 0.75, h * 0.85);
      path.lineTo(w, h * 0.25);
      final neckPaint = Paint()
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke
        ..color = paint.color.withOpacity(0.5);
      canvas.drawLine(Offset(w * 0.25, h * 0.45), Offset(w * 0.75, h * 0.45), neckPaint);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PatternPainter old) =>
      old.isM != isM || old.confirmed != confirmed;
}
