import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/schedule_card.dart';
import '../controllers/search_controller.dart';
import '../widgets/search_form.dart';

class SearchView extends GetView<TrainSearchController> {
  const SearchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Find a train'),
        automaticallyImplyLeading: Navigator.of(context).canPop(),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            SearchForm(onSearch: controller.searchTrains),
            const SizedBox(height: 24),
            Obx(() => _results(context)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    if (controller.isSearching.value) {
      return const SkeletonCards(count: 2, height: 168);
    }

    if (controller.hasError.value) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        iconColor: context.palette.danger,
        title: "Couldn't connect to Swift Rails",
        subtitle: 'Check your connection and try again.',
        buttonLabel: 'Try again',
        onButtonTap: controller.searchTrains,
      );
    }

    if (!controller.hasSearched.value) {
      return controller.recentSearches.isEmpty
          ? const AppEmptyState(
              icon: Icons.route_rounded,
              title: 'Where to?',
              subtitle: 'Choose your stations and a day to see the trains.',
            )
          : _recent(context);
    }

    final trains = controller.visibleResults;
    if (trains.isEmpty) {
      final hadTrains = controller.searchResults.isNotEmpty;
      return AppEmptyState(
        icon: Icons.train_rounded,
        title: hadTrains ? 'Today\'s trains have left' : 'No trains that day',
        subtitle: 'Nothing left to book on this route for '
            '${Fmt.day(controller.selectedDate.value)}.',
        buttonLabel: controller.canSearchNextDay ? 'Try the next day' : null,
        buttonIcon: const Icon(Icons.arrow_forward_rounded),
        onButtonTap: controller.searchNextDay,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${trains.length} train${trains.length == 1 ? '' : 's'} · '
          '${Fmt.day(controller.selectedDate.value)}',
          style: context.text.titleLarge,
        ),
        const SizedBox(height: 12),
        if (trains.length > 1) ...[
          SegmentedButton<TrainSort>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: TrainSort.earliest, label: Text('Earliest')),
              ButtonSegment(value: TrainSort.fastest, label: Text('Fastest')),
            ],
            selected: {controller.sort.value},
            onSelectionChanged: (choice) =>
                controller.sort.value = choice.first,
          ),
          const SizedBox(height: 14),
        ],
        for (final train in trains)
          ScheduleCard(schedule: train, fromPrice: controller.lowestFare.value),
      ],
    );
  }

  Widget _recent(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child:
                    Text('Recent searches', style: context.text.titleLarge)),
            TextButton(
              onPressed: controller.clearRecentSearches,
              child: const Text('Clear'),
            ),
          ],
        ),
        for (final search in controller.recentSearches)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.history_rounded, color: p.muted),
            title: Text('${search['fromName']} → ${search['toName']}'),
            trailing: Icon(Icons.north_west_rounded, size: 18, color: p.muted),
            onTap: () => controller.searchByCriteria(
              fromName: search['fromName'],
              toName: search['toName'],
              date: controller.selectedDate.value,
            ),
          ),
      ],
    );
  }
}
