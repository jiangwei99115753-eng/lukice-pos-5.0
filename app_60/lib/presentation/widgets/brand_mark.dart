import 'package:flutter/material.dart';

import '../../core/themes/app_colors.dart';

/// Shared Lukice POS brand mark (orange + L), matches launcher icon.
class BrandMark extends StatelessWidget {
  final double radius;

  const BrandMark({
    this.radius = 18,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brand,
      backgroundImage: const AssetImage('assets/brand/brand_mark.png'),
    );
  }
}
