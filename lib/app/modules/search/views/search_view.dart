import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/schedule_model.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/schedule_card.dart';
import '../controllers/search_controller.dart';
import '../widgets/date_strip.dart';
import '../widgets/search_form.dart';
import '../widgets/search_summary.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  /// The form makes way for the trains after a search, until it is asked for again.
  bool _isEditing = false;

  TrainSearchController get controller => Get.find<TrainSearchController>();

  bool get _showsResults =>
      controller.isSearching.value ||
      controller.hasSearched.value ||
      controller.hasError.value;

  void _search() {
    setState(() => _isEditing = false);
    controller.searchTrains();
  }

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
            Obx(() => _showsResults && !_isEditing
                ? Column(
                    children: [
                      SearchSummary(
                          onEdit: () => setState(() => _isEditing = true)),
                      const SizedBox(height: 12),
                      const DateStrip(),
                    ],
                  )
                : SearchForm(onSearch: _search)),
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
        title: "Couldn't connect to SwyftRails",
        subtitle: 'Check your connection and try again.',
        buttonLabel: 'Try again',
        onButtonTap: controller.searchTrains,
      );
    }

    if (!controller.hasSearched.value) {
      return controller.recentSearches.isEmpty
          ? const _WhereTo()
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

    final quickest = trains.map(_length).reduce((a, b) => a < b ? a : b);
    final hasOneFastest =
        trains.where((t) => _length(t) == quickest).length == 1;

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
              ButtonSegment(value: TrainSort.earliest, label: Text('Earliest')),
              ButtonSegment(value: TrainSort.fastest, label: Text('Fastest')),
            ],
            selected: {controller.sort.value},
            onSelectionChanged: (choice) =>
                controller.sort.value = choice.first,
          ),
          const SizedBox(height: 14),
        ],
        for (final train in trains)
          ScheduleCard(
            schedule: train,
            fromPrice: controller.lowestFare.value,
            isFastest: trains.length > 1 &&
                hasOneFastest &&
                _length(train) == quickest,
          ),
      ],
    );
  }

  static Duration _length(ScheduleModel train) =>
      train.arrivalTime.difference(train.departureTime);

  Widget _recent(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text('Recent searches', style: context.text.titleLarge)),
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

/// Shown before the first search.
class _WhereTo extends StatelessWidget {
  const _WhereTo();

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            Image.asset(
              'assets/images/journey.webp',
              height: 260,
              width: double.infinity,
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.1),
              excludeFromSemantics: true,
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x001A1230), Color(0xE61A1230)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Where to?',
                      style: context.text.headlineSmall
                          ?.copyWith(color: Colors.white)),
                  Text('Choose your stations and a day to see the trains.',
                      style: context.text.bodyMedium
                          ?.copyWith(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      );
}
