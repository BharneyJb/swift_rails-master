import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme/app_palette.dart';
import 'app_widgets.dart';

/// One of a few options shown side by side.
class ChoiceTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const ChoiceTile({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: isSelected,
      child: AppPanel(
        color: isSelected ? p.brandSoft : p.surface,
        borderColor: isSelected ? p.brand : null,
        borderWidth: isSelected ? 2 : 1,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: context.text.titleMedium
                          ?.copyWith(color: isSelected ? p.brand : p.ink)),
                  if (subtitle != null)
                    Text(subtitle!, style: context.text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: isSelected ? p.brand : p.line,
            ),
          ],
        ),
      ),
    );
  }
}
