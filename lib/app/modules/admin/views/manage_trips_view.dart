import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_snack.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/trip_management_controller.dart';
import '../widgets/confirm_delete.dart';

class ManageTripsView extends GetView<TripManagementController> {
  const ManageTripsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Timetable')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _TripForm(controller: controller),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add trip'),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.trips.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.trips.isEmpty) {
          return const AppEmptyState(
            icon: Icons.schedule_rounded,
            title: 'No trips yet',
            subtitle: 'Add one so passengers have something to book.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: controller.trips.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final trip = controller.trips[index];
              final departure = Fmt.parse(trip['departureTime']);
              final gone =
                  departure != null && departure.isBefore(DateTime.now());
              return AppPanel(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${trip['from']} to ${trip['to']}',
                              style: context.text.titleMedium),
                          Text(
                              '${trip['name']} · ${Fmt.date(departure)}, '
                              '${Fmt.time(departure)}',
                              style: context.text.bodySmall),
                          Text(
                              gone
                                  ? 'Left'
                                  : '${trip['available_seats']} seats free',
                              style: context.text.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete trip',
                      icon: Icon(Icons.delete_outline, color: context.palette.muted),
                      onPressed: () => confirmDelete(
                        context,
                        'Delete this trip?',
                        () => controller.delete(trip['id'] as int),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

class _TripForm extends StatefulWidget {
  final TripManagementController controller;
  const _TripForm({required this.controller});

  @override
  State<_TripForm> createState() => _TripFormState();
}

class _TripFormState extends State<_TripForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  int? _train, _from, _to;
  DateTime? _departure, _arrival;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Asks for a day and then a time of day.
  Future<DateTime?> _pick(DateTime? start) async {
    final now = DateTime.now();
    final initial = start ?? now.add(const Duration(days: 1));
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (day == null || !mounted) return null;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null) return null;
    return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  }

  Widget _timeField(String label, DateTime? value, VoidCallback onTap) =>
      AppPanel(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.event_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value == null
                  ? label
                  : '$label: ${Fmt.date(value)}, ${Fmt.time(value)}'),
            ),
          ],
        ),
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_departure == null || _arrival == null) {
      AppSnack.error('Times missing', 'Choose when it leaves and arrives');
      return;
    }
    if (!_arrival!.isAfter(_departure!)) {
      AppSnack.error('Check the times', 'It must arrive after it leaves');
      return;
    }
    final saved = await widget.controller.create(
      name: _name.text.trim(),
      trainId: _train!,
      from: _from!,
      to: _to!,
      departure: _departure!,
      arrival: _arrival!,
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final stations = [
      for (final s in c.stations)
        DropdownMenuItem(value: s.id, child: Text(s.name)),
    ];
    return Padding(
      // Keeps the form above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add a trip', style: context.text.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Trip name'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Train'),
                items: [
                  for (final t in c.trains)
                    DropdownMenuItem(value: t.id, child: Text(t.code)),
                ],
                onChanged: (v) => _train = v,
                validator: (v) => v == null ? 'Choose a train' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'From'),
                isExpanded: true,
                items: stations,
                onChanged: (v) => _from = v,
                validator: (v) => v == null ? 'Choose a station' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'To'),
                isExpanded: true,
                items: stations,
                onChanged: (v) => _to = v,
                validator: (v) => v == null
                    ? 'Choose a station'
                    : v == _from
                        ? 'Choose a different station'
                        : null,
              ),
              const SizedBox(height: 12),
              _timeField('Leaves', _departure, () async {
                final value = await _pick(_departure);
                if (value != null) setState(() => _departure = value);
              }),
              const SizedBox(height: 12),
              _timeField('Arrives', _arrival, () async {
                final value = await _pick(_arrival ?? _departure);
                if (value != null) setState(() => _arrival = value);
              }),
              const SizedBox(height: 20),
              Obx(() => BusyButton(
                  label: 'Save trip', busy: c.isSaving.value, onPressed: _save)),
            ],
          ),
        ),
      ),
    );
  }
}
