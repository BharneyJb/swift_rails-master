import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/travel_class_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_snack.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../controllers/booking_controller.dart';

class ClassSelectionView extends StatefulWidget {
  const ClassSelectionView({super.key});

  @override
  State<ClassSelectionView> createState() => _ClassSelectionViewState();
}

class _ClassSelectionViewState extends State<ClassSelectionView> {
  final BookingController controller = Get.find<BookingController>();

  @override
  void initState() {
    super.initState();
    final schedule = Get.arguments as ScheduleModel?;
    // Not during the first build: this changes what the screen is showing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (schedule != null) {
        controller.initForSchedule(schedule);
      } else {
        Get.back();
        AppSnack.error('No train chosen', 'Please choose a train first.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a class'),
        bottom: const BookingSteps(0),
      ),
      body: Obx(() {
        final schedule = controller.selectedSchedule.value;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (schedule != null) ...[
              AppPanel(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(schedule.trainName,
                                style: context.text.bodySmall)),
                        Text(Fmt.day(schedule.departureTime),
                            style: context.text.labelMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    RouteLine(
                      from: schedule.from,
                      to: schedule.to,
                      departure: schedule.departureTime,
                      arrival: schedule.arrivalTime,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (controller.fareOptions.isNotEmpty)
              for (final option in controller.fareOptions) _card(option)
            else if (controller.isLoading.value || schedule == null)
              const SkeletonCards(count: 2, height: 230)
            else
              AppEmptyState(
                icon: Icons.event_seat_rounded,
                title: 'No travel classes to show',
                subtitle: 'They may not have loaded. Please try again.',
                buttonLabel: 'Try again',
                onButtonTap: controller.fetchFareOptions,
              ),
          ],
        );
      }),
    );
  }

  Widget _card(TravelClassModel option) {
    final p = context.palette;
    final isSelected = controller.selectedTravelClass.value?.travelClassId ==
        option.travelClassId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppPanel(
        padding: EdgeInsets.zero,
        borderColor: isSelected ? p.brand : null,
        borderWidth: isSelected ? 2 : 1,
        onTap: () {
          controller.selectTravelClass(option);
          Get.toNamed(AppRoutes.SEAT_SELECTION);
        },
        child: Column(
          children: [
            // Ink keeps the tap ripple visible over the photo
            Ink.image(
              height: 150,
              image: AssetImage(_photoFor(option.travelClass)),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.05),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Large text is made to fit, not broken mid-word
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(option.travelClass,
                              style: context.text.headlineSmall),
                        ),
                        const SizedBox(height: 2),
                        Text('Child ${Fmt.money(option.childAmount)}',
                            style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(Fmt.money(option.adultAmount),
                      style: context.text.headlineMedium),
                  const SizedBox(width: 10),
                  Icon(Icons.arrow_forward_rounded, size: 20, color: p.brand),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Staff name the classes, so this goes by the words they are likely to use.
  static String _photoFor(String travelClass) {
    final name = travelClass.toLowerCase();
    bool has(List<String> words) => words.any(name.contains);
    if (has(['first', 'vip', 'luxury'])) {
      return 'assets/images/class_first.webp';
    }
    if (has(['business', 'executive', 'premium'])) {
      return 'assets/images/class_business.webp';
    }
    return 'assets/images/coach.webp';
  }
}
