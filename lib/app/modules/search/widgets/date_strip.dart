import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../controllers/search_controller.dart';

/// The next two weeks, to look at another day's trains with one tap.
class DateStrip extends StatefulWidget {
  const DateStrip({super.key});

  @override
  State<DateStrip> createState() => _DateStripState();
}

class _DateStripState extends State<DateStrip> {
  static const _days = 14;
  static const _width = 60.0;
  static const _gap = 8.0;

  final TrainSearchController _search = Get.find();
  late final DateTime _first;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = _search.selectedDate.value;
    // A date picked further ahead starts the strip a few days before it
    final isFar = chosen.isAfter(DateTime(now.year, now.month, now.day + 10));
    _first =
        isFar ? DateTime(chosen.year, chosen.month, chosen.day - 3) : today;
    final index = DateTime.utc(chosen.year, chosen.month, chosen.day)
        .difference(DateTime.utc(_first.year, _first.month, _first.day))
        .inDays;
    _scroll = ScrollController(
        initialScrollOffset:
            ((index - 1).clamp(0, _days) * (_width + _gap)).toDouble());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(44) + 24,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // Days slide off the edge of the screen, not of the page margin
        clipBehavior: Clip.none,
        itemCount: _days,
        separatorBuilder: (_, __) => const SizedBox(width: _gap),
        itemBuilder: (context, i) =>
            _day(context, DateTime(_first.year, _first.month, _first.day + i)),
      ),
    );
  }

  Widget _day(BuildContext context, DateTime day) {
    final p = context.palette;
    final isToday = Fmt.isSameDay(day, DateTime.now());
    return Obx(() {
      final isChosen = Fmt.isSameDay(day, _search.selectedDate.value);
      return Semantics(
        button: true,
        selected: isChosen,
        label: DateFormat('EEEE d MMMM').format(day),
        excludeSemantics: true,
        child: Material(
          color: isChosen ? p.brand : p.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: isChosen ? p.brand : p.line),
          ),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              // Today keeps the time, like the Today chip on the form
              _search.selectDate(isToday ? DateTime.now() : day);
            },
            child: SizedBox(
              width: _width,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(isToday ? 'Today' : DateFormat('EEE').format(day),
                        style: context.text.labelMedium
                            ?.copyWith(color: isChosen ? p.onBrand : p.muted)),
                    Text('${day.day}',
                        style: context.text.titleLarge
                            ?.copyWith(color: isChosen ? p.onBrand : p.ink)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
