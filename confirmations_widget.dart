import 'package:flutter/material.dart';

class ConfirmationsWidget extends StatelessWidget {
  final List<String> confirmations;
  final List<String> warnings;

  const ConfirmationsWidget({
    super.key,
    required this.confirmations,
    required this.warnings,
  });

  @override
  Widget build(BuildContext context) {
    if (confirmations.isEmpty && warnings.isEmpty) return const SizedBox.shrink();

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
            'SIGNAL BREAKDOWN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          if (confirmations.isNotEmpty) ...[
            ...confirmations.map((c) => _row(c, true)),
          ],
          if (warnings.isNotEmpty) ...[
            if (confirmations.isNotEmpty) const SizedBox(height: 4),
            ...warnings.map((w) => _row(w, false)),
          ],
        ],
      ),
    );
  }

  Widget _row(String text, bool isPositive) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 3),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isPositive
                    ? const Color(0xFF3B6D11)
                    : const Color(0xFFBA7517),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  color: isPositive
                      ? const Color(0xFF27500A)
                      : const Color(0xFF633806),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
}
