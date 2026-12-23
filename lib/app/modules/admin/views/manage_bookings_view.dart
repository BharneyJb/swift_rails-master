import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../config/theme/app_colors.dart';
import '../controllers/booking_management_controller.dart';

class ManageBookingsView extends GetView<BookingManagementController> {
  const ManageBookingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Bookings'),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.bookings.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.bookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.book_online, size: 64, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                const Text('No bookings found'),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => controller.fetchBookings(),
                  child: const Text('Refresh'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchBookings,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('Passenger')),
                  DataColumn(label: Text('Train')),
                  DataColumn(label: Text('Route')),
                  DataColumn(label: Text('Departure')),
                  DataColumn(label: Text('Seats')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Payment')),
                  DataColumn(label: Text('Action')),
                ],
                rows: controller.bookings.map(_buildRow).toList(),
              ),
            ),
          ),
        );
      }),
    );
  }

  DataRow _buildRow(dynamic booking) {
    final departure = DateTime.tryParse(booking['departureTime'] ?? '');
    final total = booking['totalAmount'] as num?;

    return DataRow(
      cells: [
        DataCell(Text(booking['id'].toString())),
        DataCell(Text(booking['passengerName'] ?? 'N/A')),
        DataCell(Text(booking['trainName'] ?? 'N/A')),
        DataCell(Text(
            '${booking['fromStation'] ?? 'N/A'} to ${booking['toStation'] ?? 'N/A'}')),
        DataCell(Text(departure == null
            ? 'N/A'
            : DateFormat('d MMM yyyy, HH:mm').format(departure.toLocal()))),
        DataCell(Text(booking['seats'] ?? 'None')),
        DataCell(Text(total == null
            ? 'N/A'
            : '₦${NumberFormat('#,##0').format(total)}')),
        DataCell(_buildStatus(booking['status'] ?? 'Pending')),
        DataCell(Text(booking['paymentStatus'] ?? 'unpaid')),
        DataCell(booking['status'] == 'Cancelled'
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'Cancel booking',
                icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                onPressed: () => _confirmCancel(booking),
              )),
      ],
    );
  }

  void _confirmCancel(dynamic booking) {
    final id = booking['id'] as int;
    final refundNote = booking['status'] == 'Paid'
        ? ' It has been paid for, so it will be marked as due a refund. The refund itself is not sent automatically.'
        : '';

    Get.defaultDialog(
      title: 'Cancel Booking',
      middleText: 'Are you sure you want to cancel booking #$id?$refundNote',
      textConfirm: 'Cancel booking',
      textCancel: 'Keep it',
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back();
        final success = await controller.cancelBooking(id);
        if (success) Get.snackbar('Success', 'Booking #$id cancelled');
      },
    );
  }

  Widget _buildStatus(String status) {
    final color = switch (status) {
      'Paid' || 'Confirmed' => Colors.green,
      'Cancelled' => Colors.red,
      'Expired' => Colors.grey,
      _ => Colors.orange,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
