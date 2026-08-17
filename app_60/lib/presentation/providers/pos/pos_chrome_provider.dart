import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether POS top/bottom chrome is visible (auto-hide while scrolling products).
final posChromeVisibleProvider = StateProvider<bool>((ref) => true);
