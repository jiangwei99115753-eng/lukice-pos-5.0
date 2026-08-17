import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Desktop left NavigationRail: collapsed by default; expand via menu button.
final mainNavExpandedProvider = StateProvider<bool>((ref) => false);
