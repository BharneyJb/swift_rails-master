import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/ticket_scanner_controller.dart';

class TicketScannerView extends StatefulWidget {
  const TicketScannerView({super.key});

  @override
  State<TicketScannerView> createState() => _TicketScannerViewState();
}

class _TicketScannerViewState extends State<TicketScannerView> {
  final controller = Get.find<TicketScannerController>();
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check tickets')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 280,
              child: MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code != null) controller.check(code);
                },
                errorBuilder: (context, error) => Container(
                  color: context.palette.surfaceAlt,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24),
                  child: const Text(
                    'The camera is not available. Allow it in your phone '
                    'settings, or type the ticket code below.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Obx(() => _result(context)),
          const SizedBox(height: 16),
          TextField(
            controller: _typed,
            decoration: const InputDecoration(labelText: 'Ticket code'),
            autocorrect: false,
            onSubmitted: controller.check,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => controller.check(_typed.text),
            child: const Text('Check code'),
          ),
        ],
      ),
    );
  }

  Widget _result(BuildContext context) {
    if (controller.isChecking.value) {
      return const Center(child: CircularProgressIndicator());
    }
    final p = controller.passenger.value;
    final refusal = controller.refusal.value;
    if (p == null && refusal.isEmpty) {
      return Text('Point the camera at the QR code on the ticket.',
          textAlign: TextAlign.center, style: context.text.bodyMedium);
    }
    final ok = p != null;
    return AppPanel(
      borderColor: ok ? Colors.green : Colors.red,
      borderWidth: 2,
      child: Column(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 48, color: ok ? Colors.green : Colors.red),
          const SizedBox(height: 8),
          Text(ok ? 'Let them board' : 'Do not board',
              style: context.text.titleLarge),
          if (ok) ...[
            Text('${p['passengerName']}', style: context.text.titleMedium),
            Text('${p['fromStation']} to ${p['toStation']}'),
            Text('Seats ${p['seats']} · '
                '${Fmt.time(Fmt.parse(p['departureTime']))}'),
          ] else
            Text(refusal, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              _typed.clear();
              controller.reset();
            },
            child: const Text('Next ticket'),
          ),
        ],
      ),
    );
  }
}
