import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../config/theme/app_theme.dart';
import '../../../core/services/storage_service.dart';
import '../../../widgets/app_widgets.dart';
import '../../search/controllers/search_controller.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final StorageService _storage = Get.find();
  late ThemeMode _mode = AppTheme.modeFrom(_storage.themeMode);

  void _setMode(ThemeMode mode) {
    setState(() => _mode = mode);
    _storage.saveThemeMode(mode.name);
    Get.changeThemeMode(mode);
  }

  void _clearSearches() {
    if (Get.isRegistered<TrainSearchController>()) {
      Get.find<TrainSearchController>().clearRecentSearches();
    } else {
      _storage.saveRecentSearches([]);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasSearches = _storage.recentSearches.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          AppPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appearance', style: context.text.titleMedium),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ButtonSegment(
                          value: ThemeMode.system, label: Text('Phone')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (choice) => _setMode(choice.first),
                  ),
                ),
                const SizedBox(height: 10),
                Text('"Phone" follows your phone\'s own setting.',
                    style: context.text.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppPanel(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recent searches', style: context.text.titleMedium),
                      Text(
                        hasSearches
                            ? 'Saved on this phone only.'
                            : 'Nothing saved.',
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: hasSearches ? _clearSearches : null,
                  child: const Text('Clear'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
