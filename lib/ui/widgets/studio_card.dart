import 'package:flutter/material.dart';

import '../studio_palette.dart';

class StudioCard extends StatelessWidget {
  const StudioCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudioPalette.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
  }
}
