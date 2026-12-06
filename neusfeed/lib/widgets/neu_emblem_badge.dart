import 'package:flutter/material.dart';

// ============================================================================
// CICS OFFICIAL SEAL / EMBLEM WIDGET
// ============================================================================
class NEUEmblemBadge extends StatelessWidget {
  final double size;
  const NEUEmblemBadge({super.key, this.size = 62});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/cics_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.account_balance,
              size: size * 0.6,
              color: const Color(0xFF081E3F),
            );
          },
        ),
      ),
    );
  }
}