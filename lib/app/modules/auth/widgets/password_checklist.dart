import 'package:flutter/material.dart';
import '../../../../views/utils/form_validators.dart';
import '../../../config/theme/app_palette.dart';

/// The password rules, each ticked off as it is met while typing.
class PasswordChecklist extends StatelessWidget {
  final TextEditingController controller;
  const PasswordChecklist({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final rule in FormValidators.passwordRules)
            _rule(context, p, rule.name, rule.isMet(controller.text)),
        ],
      ),
    );
  }

  Widget _rule(BuildContext context, AppPalette p, String name, bool isMet) =>
      Semantics(
        label: '$name, ${isMet ? 'done' : 'not yet'}',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isMet ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 18,
              color: isMet ? p.success : p.muted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${name[0].toUpperCase()}${name.substring(1)}',
                style: context.text.bodySmall
                    ?.copyWith(color: isMet ? p.success : p.muted),
              ),
            ),
          ],
        ),
      );
}
