import 'package:flutter/material.dart';

import '../../../core/app_brand.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_sizes.dart';
import '../../widgets/brand_mark.dart';

class AuthLoadingScreen extends StatelessWidget {
  const AuthLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(radius: 30),
            SizedBox(height: AppSizes.padding),
            Text(
              kAppDisplayName,
              style: TextStyle(
                color: AppColors.charcoal,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: AppSizes.paddingLarge),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
