import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/coach_management_controller.dart';
import '../widgets/confirm_delete.dart';

class ManageCoachesView extends GetView<CoachManagementController> {
  const ManageCoachesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coaches and seats')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _CoachForm(controller: controller),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add coach'),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.coaches.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.coaches.isEmpty) {
          return const AppEmptyState(
            icon: Icons.event_seat_rounded,
            title: 'No coaches yet',
            subtitle: 'Add one to give a train some seats.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: controller.coaches.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final coach = controller.coaches[index];
              final id = coach['id'] as int;
              return AppPanel(
                onTap: () => _openSeats(context, coach),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              'Train ${coach['trainCode']} · '
                              'Coach ${coach['code']}',
                              style: context.text.titleMedium),
                          Text(
                              '${coach['travelClass']} · '
                              '${coach['seatCount']} seats',
                              style: context.text.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete coach',
                      icon: Icon(Icons.delete_outline,
                          color: context.palette.muted),
                      onPressed: () => confirmDelete(context,
                          'Delete this coach?', () => controller.delete(id)),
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

  void _openSeats(BuildContext context, Map<String, dynamic> coach) {
    final id = coach['id'] as int;
    controller.loadSeats(id);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Coach ${coach['code']}', style: sheet.text.titleLarge),
              Text('Tap a seat to take it off sale or put it back.',
                  style: sheet.text.bodySmall),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(sheet).height * 0.55),
                child: Obx(() => SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final seat in controller.seats)
                            FilterChip(
                              label: Text('${seat['code']}'),
                              tooltip: seat['status'] == 'Unavailable'
                                  ? 'Off sale'
                                  : 'On sale',
                              selected: seat['status'] != 'Unavailable',
                              onSelected: (_) =>
                                  controller.toggleSeat(id, seat),
                            ),
                        ],
                      ),
                    )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoachForm extends StatefulWidget {
  final CoachManagementController controller;
  const _CoachForm({required this.controller});

  @override
  State<_CoachForm> createState() => _CoachFormState();
}

class _CoachFormState extends State<_CoachForm> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _seats = TextEditingController(text: '20');
  int? _train, _travelClass;

  @override
  void dispose() {
    _code.dispose();
    _seats.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await widget.controller.create(
      code: _code.text.trim(),
      trainId: _train!,
      travelClassId: _travelClass!,
      seatCount: int.parse(_seats.text),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add a coach', style: context.text.titleLarge),
              const SizedBox(height: 16),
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
                decoration: const InputDecoration(labelText: 'Class'),
                items: [
                  for (final t in c.classes)
                    DropdownMenuItem(
                        value: t.travelClassId, child: Text(t.travelClass)),
                ],
                onChanged: (v) => _travelClass = v,
                validator: (v) => v == null ? 'Choose a class' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _code,
                decoration:
                    const InputDecoration(labelText: 'Coach code, for example A'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a code' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _seats,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Number of seats'),
                validator: (v) {
                  final count = int.tryParse(v ?? '');
                  return count == null || count > 100
                      ? 'Between 0 and 100'
                      : null;
                },
              ),
              const SizedBox(height: 20),
              Obx(() => BusyButton(
                  label: 'Save coach',
                  busy: c.isSaving.value,
                  onPressed: _save)),
            ],
          ),
        ),
      ),
    );
  }
}
