import 'package:flutter/material.dart';

import '../../domain/entities/receipt_shop_info.dart';

/// Thermal-paper style on-screen receipt (logo + monospace body).
class ReceiptPaperPreview extends StatelessWidget {
  final String bodyText;
  final double logoSize;
  final double maxWidth;

  const ReceiptPaperPreview({
    super.key,
    required this.bodyText,
    this.logoSize = 56,
    this.maxWidth = 320,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF4F1EC),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFD9D2C8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  ReceiptShopInfo.logoAsset,
                  width: logoSize,
                  height: logoSize,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.storefront,
                    size: logoSize * 0.75,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                SelectableText(
                  bodyText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.35,
                    color: Color(0xFF1A1A1A),
                    letterSpacing: 0.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
