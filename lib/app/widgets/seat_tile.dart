import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';

enum SeatState { free, selected, taken }

/// How one seat looks, wherever the app draws a coach.
class SeatTile extends StatelessWidget {
  final String label;
  final SeatState state;
  const SeatTile({super.key, required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (background, border, ink) = switch (state) {
      SeatState.selected => (p.brand, p.brand, p.onBrand),
      SeatState.free => (p.brandSoft, p.brandSoft, p.brand),
      SeatState.taken => (Colors.transparent, p.line, p.muted),
    };
    return Padding(
      padding: const EdgeInsets.all(4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: border, width: 1.5),
          // Rounded at the headrest
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(14), bottom: Radius.circular(8)),
        ),
        child: state == SeatState.taken
            ? Icon(Icons.close_rounded, size: 16, color: ink)
            : Text(
                label,
                style: context.text.labelLarge?.copyWith(color: ink),
                textScaler: TextScaler.noScaling,
              ),
      ),
    );
  }
}
