import 'package:flutter/material.dart';
import '../../../config/theme/app_palette.dart';
import '../../../widgets/seat_tile.dart';

/// A small copy of the seat screen. It uses the same [SeatTile], so it always
/// matches what passengers see when they book.
class SeatPreview extends StatelessWidget {
  const SeatPreview({super.key});

  static const _selected = 6;
  static const _taken = {3, 8, 9};
  static const _rows = 3;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    Widget seat(int number) => Expanded(
          child: SeatTile(
            label: '$number',
            state: number == _selected
                ? SeatState.selected
                : _taken.contains(number)
                    ? SeatState.taken
                    : SeatState.free,
          ),
        );

    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 290,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(44), bottom: Radius.circular(20)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x59000000),
                blurRadius: 28,
                offset: Offset(0, 12)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Front of coach', style: context.text.labelMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final label in ['Window', 'Aisle', '', 'Aisle', 'Window'])
                  if (label.isEmpty)
                    const SizedBox(width: 28)
                  else
                    Expanded(
                      child: Text(label,
                          style: context.text.labelSmall,
                          textAlign: TextAlign.center),
                    ),
              ],
            ),
            const SizedBox(height: 4),
            for (var row = 0; row < _rows; row++)
              Row(
                children: [
                  seat(row * 4 + 1),
                  seat(row * 4 + 2),
                  SizedBox(
                    width: 28,
                    child: Text('${row + 1}',
                        style: context.text.labelSmall,
                        textAlign: TextAlign.center),
                  ),
                  seat(row * 4 + 3),
                  seat(row * 4 + 4),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
