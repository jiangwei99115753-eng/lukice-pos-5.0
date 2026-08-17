import 'package:flutter/material.dart';

/// P9: no desktop chrome; pass through.
class KioskFrame extends StatelessWidget {
  final Widget child;

  const KioskFrame({required this.child, super.key});

  @override
  Widget build(BuildContext context) => child;
}
