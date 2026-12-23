import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../controllers/search_controller.dart';

/// The route that was searched for. Tapping it brings the form back.
class SearchSummary extends StatelessWidget {
  final VoidCallback onEdit;
  const SearchSummary({super.key, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final search = Get.find<TrainSearchController>();

    Widget stop(String? name, Widget mark) => Row(
          children: [
            mark,
            const SizedBox(width: 12),
            Expanded(
              child: Text(name ?? '',
                  style: context.text.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        );

    return AppPanel(
      onTap: onEdit,
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Obx(() => Column(
                  children: [
                    stop(search.fromStation.value?.nameAndCity,
                        LineStop(color: p.brand)),
                    const SizedBox(height: 8),
                    stop(search.toStation.value?.nameAndCity,
                        LineStop(color: p.accent, filled: true)),
                  ],
                )),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Edit search',
            onPressed: onEdit,
            icon: Icon(Icons.edit_rounded, size: 20, color: p.brand),
            style: IconButton.styleFrom(
                backgroundColor: p.brandSoft, minimumSize: const Size(44, 44)),
          ),
        ],
      ),
    );
  }
}
