import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/conductor.dart';
import '../../../widgets/app_widgets.dart';
import '../../tickets/views/ticket_details_view.dart';
import '../controllers/notifications_controller.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Obx(() {
        final notices = controller.notices;
        if (controller.tickets.isLoading.value && notices.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SkeletonCards(height: 84),
          );
        }
        if (controller.tickets.hasError.value && notices.isEmpty) {
          return AppEmptyState(
            mood: ConductorMood.sorry,
            title: 'Couldn\'t check your trips',
            subtitle: 'Check your connection and try again.',
            buttonLabel: 'Try again',
            onButtonTap: controller.tickets.fetchTickets,
          );
        }
        if (notices.isEmpty) {
          return const AppEmptyState(
            mood: ConductorMood.hello,
            title: 'Nothing new',
            subtitle: 'Unpaid bookings, refunds and trips leaving within a day '
                'show up here.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.tickets.fetchTickets,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            itemCount: notices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _card(context, notices[index]),
          ),
        );
      }),
    );
  }

  Widget _card(BuildContext context, Notice notice) {
    final p = context.palette;
    final sign = switch (notice.kind) {
      NoticeKind.payment => CircleAvatar(
          radius: 22,
          backgroundColor: p.accentSoft,
          child: Icon(Icons.timer_outlined, color: p.accentInk, size: 22),
        ),
      NoticeKind.departure => const Conductor(ConductorMood.hello, size: 44),
      NoticeKind.arrival => const Conductor(ConductorMood.happy, size: 44),
      NoticeKind.refund => const Conductor(ConductorMood.sorry, size: 44),
    };
    return AppPanel(
      onTap: () => Get.to(() => TicketDetailsView(ticket: notice.trip.data)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sign,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.title, style: context.text.titleMedium),
                const SizedBox(height: 2),
                Text(notice.message, style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
