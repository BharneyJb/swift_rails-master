import 'package:flutter/material.dart';
import '../../../config/theme/app_palette.dart';
import '../../../widgets/app_widgets.dart';

class HelpView extends StatelessWidget {
  const HelpView({super.key});

  static const _answers = [
    (
      'How do I book a train?',
      'Choose your stations and a day, then pick a train, a class and a seat. '
          'Your ticket appears under Tickets once the payment is confirmed.'
    ),
    (
      'How long is my seat held?',
      'For a few minutes after you start paying. The booking shows a '
          'countdown. If it runs out, you can still pay as long as nobody else '
          'has booked the seat.'
    ),
    (
      'My payment didn\'t go through. What now?',
      'Open the booking under Tickets and tap Complete Payment. If an earlier '
          'attempt did go through, you won\'t be charged again.'
    ),
    (
      'Can I cancel a booking?',
      'You can cancel a booking you haven\'t paid for: open it under Tickets '
          'and tap Cancel booking. Paid tickets can only be cancelled by '
          'Swift Rails staff.'
    ),
    (
      'What do I show at the station?',
      'The QR code on your ticket. Open it under Tickets before you get to '
          'the gate, in case the signal is poor.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          AppPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, (question, answer)) in _answers.indexed) ...[
                  if (index > 0) const Divider(),
                  ExpansionTile(
                    shape: const Border(),
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    iconColor: p.brand,
                    collapsedIconColor: p.muted,
                    title: Text(question, style: context.text.titleMedium),
                    children: [
                      Text(answer,
                          style: context.text.bodyMedium
                              ?.copyWith(color: p.muted)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
