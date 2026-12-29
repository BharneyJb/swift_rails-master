import 'package:flutter/material.dart';

/// Asks before something is removed for good.
Future<void> confirmDelete(
    BuildContext context, String question, Future<void> Function() delete) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(question),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Keep it')),
        TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete')),
      ],
    ),
  );
  if (yes == true) await delete();
}
