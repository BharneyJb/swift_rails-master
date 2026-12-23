import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/station_model.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/conductor.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../controllers/search_controller.dart';

/// From, to and date. Used on the Home and Search tabs, which share one search.
class SearchForm extends StatelessWidget {
  final VoidCallback onSearch;
  const SearchForm({super.key, required this.onSearch});

  TrainSearchController get controller => Get.find<TrainSearchController>();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppPanel(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.centerRight,
            children: [
              Column(
                children: [
                  Obx(() => _stationRow(
                      context, 'From', controller.fromStation.value, true)),
                  const Padding(
                    padding: EdgeInsets.only(left: 28),
                    child: Divider(),
                  ),
                  Obx(() => _stationRow(
                      context, 'To', controller.toStation.value, false)),
                ],
              ),
              IconButton.filledTonal(
                tooltip: 'Swap stations',
                onPressed: controller.swapStations,
                icon: Icon(Icons.swap_vert_rounded, color: p.brand),
                style: IconButton.styleFrom(
                    backgroundColor: p.brandSoft,
                    minimumSize: const Size(48, 48)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Obx(() => _dateRow(context, controller.selectedDate.value)),
          const SizedBox(height: 16),
          Obx(() => BusyButton(
                label: 'Search trains',
                busy: controller.isSearching.value,
                onPressed: onSearch,
              )),
        ],
      ),
    );
  }

  Widget _stationRow(
      BuildContext context, String label, StationModel? station, bool isFrom) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: '$label station: ${station?.name ?? 'not chosen'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _pickStation(context, isFrom),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              LineStop(color: isFrom ? p.brand : p.accent, filled: !isFrom),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.bodySmall),
                    Text(
                      station?.nameAndCity ?? 'Choose a station',
                      style: context.text.titleMedium
                          ?.copyWith(color: station == null ? p.muted : p.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 56), // room for the swap button
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateRow(BuildContext context, DateTime selected) {
    final p = context.palette;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final isToday = Fmt.isSameDay(selected, now);
    final isTomorrow = Fmt.isSameDay(selected, tomorrow);
    final isOther = !isToday && !isTomorrow;

    Widget chip(String label, bool isSelected, VoidCallback onTap,
            {IconData? icon}) =>
        ChoiceChip(
          selected: isSelected,
          onSelected: (_) => onTap(),
          avatar: icon == null
              ? null
              : Icon(icon, size: 18, color: isSelected ? p.brand : p.muted),
          label: Text(label),
          labelStyle: context.text.labelLarge
              ?.copyWith(color: isSelected ? p.brand : p.ink),
        );

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        children: [
          chip('Today', isToday, () => controller.selectDate(now)),
          chip('Tomorrow', isTomorrow, () => controller.selectDate(tomorrow)),
          chip(isOther ? Fmt.date(selected) : 'Pick a date', isOther,
              () => _pickDate(context),
              icon: Icons.calendar_today_rounded),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate.value,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: TrainSearchController.daysAhead)),
    );
    if (picked != null) controller.selectDate(picked);
  }

  void _pickStation(BuildContext context, bool isFrom) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _StationPicker(isFrom: isFrom),
    );
  }
}

class _StationPicker extends StatefulWidget {
  final bool isFrom;
  const _StationPicker({required this.isFrom});

  @override
  State<_StationPicker> createState() => _StationPickerState();
}

class _StationPickerState extends State<_StationPicker> {
  final TrainSearchController controller = Get.find();
  String _query = '';

  bool _matches(StationModel station) {
    final query = _query.trim().toLowerCase();
    return [station.name, station.city, station.code]
        .any((text) => text.toLowerCase().contains(query));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the list above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Text(widget.isFrom ? 'Leaving from' : 'Going to',
                  style: context.text.headlineSmall),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search by station or city',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: Obx(() => _list(context))),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final p = context.palette;
    if (controller.isLoading.value) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: SkeletonCards(count: 4, height: 56),
      );
    }
    if (controller.stationsFailed.value) {
      return AppEmptyState(
        mood: ConductorMood.sorry,
        title: 'Stations didn\'t load',
        subtitle: 'Check your connection and try again.',
        buttonLabel: 'Try again',
        onButtonTap: controller.fetchStations,
      );
    }

    final chosen = (widget.isFrom
            ? controller.fromStation.value
            : controller.toStation.value)
        ?.id;
    final matches = controller.stations.where(_matches).toList();
    if (matches.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No station found',
        subtitle: _query.isEmpty
            ? 'There are no stations yet.'
            : 'Nothing matches "$_query".',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final station = matches[index];
        final isChosen = station.id == chosen;
        return ListTile(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading:
              LineStop(color: isChosen ? p.accent : p.brand, filled: isChosen),
          title: Text(station.name),
          subtitle: Text(station.city),
          trailing: Text(station.code, style: context.text.labelMedium),
          onTap: () {
            controller.selectStation(station, isFrom: widget.isFrom);
            Navigator.pop(context);
          },
        );
      },
    );
  }
}
