import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';
import 'conductor.dart';

/// Reusable empty / error state widget used across the app.
/// Shows an icon or the Conductor, title, subtitle, and an optional action button.
class AppEmptyState extends StatelessWidget {
  /// Shown when there is no [mood].
  final IconData? icon;

  /// Has the Conductor say it.
  final ConductorMood? mood;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onButtonTap;
  final Widget? buttonIcon;

  const AppEmptyState({
    super.key,
    this.icon,
    this.mood,
    required this.title,
    required this.subtitle,
    this.iconColor,
    this.buttonLabel,
    this.onButtonTap,
    this.buttonIcon,
  }) : assert(icon != null || mood != null);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mood != null)
              Conductor(mood!, size: 88)
            else
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: p.brandSoft,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(icon, size: 34, color: iconColor ?? p.brand),
              ),
            const SizedBox(height: 20),
            Text(title,
                style: context.text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: context.text.bodyMedium?.copyWith(color: p.muted),
              textAlign: TextAlign.center,
            ),
            if (buttonLabel != null && onButtonTap != null) ...[
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: onButtonTap,
                icon: buttonIcon ?? const Icon(Icons.refresh_rounded),
                label: Text(buttonLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
