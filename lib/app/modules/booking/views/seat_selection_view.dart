import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/coach_model.dart';
import '../../../data/models/seat_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/booking_controller.dart';

/// Seats are listed left to right, four to a row: window, aisle, aisle, window.
const _seatsPerRow = 4;

bool _isWindow(int index) =>
    index % _seatsPerRow == 0 || index % _seatsPerRow == _seatsPerRow - 1;

class SeatSelectionView extends GetView<BookingController> {
  const SeatSelectionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose your seat'),
        bottom: const BookingSteps(1),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.coachesWithSeats.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonCards(count: 2, height: 200),
          );
        }
        if (controller.coachesWithSeats.isEmpty) {
          return AppEmptyState(
            icon: Icons.event_seat_rounded,
            title: 'No seats in this class',
            subtitle: 'Go back and try another class, or check again.',
            buttonLabel: 'Check again',
            onButtonTap: controller.fetchSeatsForClass,
          );
        }
        return _SeatPicker(
          controller: controller,
          coaches: controller.coachesWithSeats.toList(),
        );
      }),
      bottomNavigationBar: _BottomBar(controller: controller),
    );
  }
}

class _SeatPicker extends StatefulWidget {
  final BookingController controller;
  final List<CoachModel> coaches;
  const _SeatPicker({required this.controller, required this.coaches});

  @override
  State<_SeatPicker> createState() => _SeatPickerState();
}

class _SeatPickerState extends State<_SeatPicker> {
  int _coach = 0;

  int _free(CoachModel coach) =>
      coach.seats.where((s) => s.status == 'Available').length;

  /// Chooses the first free window or aisle seat, starting with the open coach.
  void _pickFor({required bool window}) {
    for (var i = 0; i < widget.coaches.length; i++) {
      final index = (_coach + i) % widget.coaches.length;
      final seats = widget.coaches[index].seats;
      for (var s = 0; s < seats.length; s++) {
        if (seats[s].status == 'Available' && _isWindow(s) == window) {
          HapticFeedback.lightImpact();
          setState(() => _coach = index);
          widget.controller.selectSeat(seats[s]);
          return;
        }
      }
    }
  }

  bool _hasFree({required bool window}) => widget.coaches.any((c) => c
      .seats.indexed
      .any((s) => s.$2.status == 'Available' && _isWindow(s.$1) == window));

  @override
  Widget build(BuildContext context) {
    // The list can be shorter after the seats are loaded again
    final selected = _coach.clamp(0, widget.coaches.length - 1);
    final coach = widget.coaches[selected];

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
      children: [
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(44) + 24,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: widget.coaches.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _coachTab(context, i, i == selected),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Pick for me:', style: context.text.bodySmall),
              ActionChip(
                label: const Text('Window'),
                onPressed:
                    _hasFree(window: true) ? () => _pickFor(window: true) : null,
              ),
              ActionChip(
                label: const Text('Aisle'),
                onPressed: _hasFree(window: false)
                    ? () => _pickFor(window: false)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _CoachMap(coach: coach, controller: widget.controller),
        ),
        const SizedBox(height: 16),
        const _Legend(),
      ],
    );
  }

  Widget _coachTab(BuildContext context, int index, bool isSelected) {
    final p = context.palette;
    final coach = widget.coaches[index];
    final free = _free(coach);
    return Semantics(
      selected: isSelected,
      child: AppPanel(
        color: isSelected ? p.brandSoft : p.surface,
        borderColor: isSelected ? p.brand : null,
        borderWidth: isSelected ? 2 : 1,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _coach = index);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Coach ${coach.code}',
                style: context.text.titleMedium
                    ?.copyWith(color: isSelected ? p.brand : p.ink)),
            Text(free == 0 ? 'Full' : '$free of ${coach.seats.length} free',
                style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The coach from above, with its nose at the top.
class _CoachMap extends StatelessWidget {
  final CoachModel coach;
  final BookingController controller;
  const _CoachMap({required this.coach, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final seats = coach.seats;
    final rows = (seats.length / _seatsPerRow).ceil();

    Widget cell(int index) => Expanded(
          child: index < seats.length
              ? _Seat(
                  seat: seats[index],
                  isWindow: _isWindow(index),
                  controller: controller,
                )
              : const SizedBox.shrink(),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.line, width: 2),
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(56), bottom: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Text('Front of coach', style: context.text.labelMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final label in ['Window', 'Aisle', '', 'Aisle', 'Window'])
                if (label.isEmpty)
                  const SizedBox(width: 32)
                else
                  Expanded(
                    child: Text(label,
                        style: context.text.labelSmall,
                        textAlign: TextAlign.center),
                  ),
            ],
          ),
          const SizedBox(height: 6),
          for (var row = 0; row < rows; row++)
            Row(
              children: [
                cell(row * _seatsPerRow),
                cell(row * _seatsPerRow + 1),
                SizedBox(
                  width: 32,
                  child: Text('${row + 1}',
                      style: context.text.labelSmall,
                      textAlign: TextAlign.center),
                ),
                cell(row * _seatsPerRow + 2),
                cell(row * _seatsPerRow + 3),
              ],
            ),
        ],
      ),
    );
  }
}

class _Seat extends StatelessWidget {
  final SeatModel seat;
  final bool isWindow;
  final BookingController controller;
  const _Seat(
      {required this.seat, required this.isWindow, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Obx(() {
      final isSelected = controller.selectedSeat.value?.id == seat.id;
      final isFree = seat.status == 'Available';

      final (background, border, ink) = isSelected
          ? (p.brand, p.brand, p.onBrand)
          : isFree
              ? (p.brandSoft, p.brandSoft, p.brand)
              : (Colors.transparent, p.line, p.muted);

      return Semantics(
        button: true,
        enabled: isFree,
        selected: isSelected,
        label: 'Seat ${seat.code}, ${isWindow ? 'window' : 'aisle'}, '
            '${isSelected ? 'selected' : isFree ? 'free' : 'taken'}',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isFree
              ? () {
                  HapticFeedback.lightImpact();
                  controller.selectSeat(seat);
                }
              : null,
          child: Padding(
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
              child: isFree || isSelected
                  ? Text(
                      seat.code.split('-').last,
                      style: context.text.labelLarge?.copyWith(color: ink),
                      textScaler: TextScaler.noScaling,
                    )
                  : Icon(Icons.close_rounded, size: 16, color: ink),
            ),
          ),
        ),
      );
    });
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget item(String label, Color fill, Color border, {bool taken = false}) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: fill,
                border: Border.all(color: border, width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: taken
                  ? Icon(Icons.close_rounded, size: 12, color: p.muted)
                  : null,
            ),
            const SizedBox(width: 6),
            Text(label, style: context.text.bodySmall),
          ],
        );

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        item('Free', p.brandSoft, p.brandSoft),
        item('Your seat', p.brand, p.brand),
        item('Taken', Colors.transparent, p.line, taken: true),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  final BookingController controller;
  const _BottomBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final seat = controller.selectedSeat.value;
      final coach = controller.selectedCoach.value;
      return ActionBar(
        child: Row(
          children: [
            Expanded(
              child: seat == null
                  ? Text('Tap a free seat to choose it',
                      style: context.text.bodySmall)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                            'Seat ${seat.code}'
                            '${coach == null ? '' : ' · Coach ${coach.code}'}',
                            style: context.text.bodySmall),
                        Text(Fmt.money(controller.totalPrice),
                            style: context.text.headlineSmall),
                      ],
                    ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: seat == null
                  ? null
                  : () => Get.toNamed(AppRoutes.PASSENGER_DETAILS),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
    });
  }
}
