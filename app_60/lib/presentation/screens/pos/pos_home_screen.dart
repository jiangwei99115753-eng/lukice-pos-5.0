import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/app_user_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import 'pos_screen.dart';
import '../restaurant/restaurant_floor_screen.dart';

/// POS tab entry: retail cart or restaurant floor by [PosMode].
class PosHomeScreen extends ConsumerWidget {
  const PosHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      authNotifierProvider.select((s) => s.session?.user.posMode ?? PosMode.retail),
    );
    if (mode == PosMode.restaurant) {
      return const RestaurantFloorScreen();
    }
    return const PosScreen();
  }
}
