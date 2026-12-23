import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../config/theme/app_palette.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Profile'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          AppPanel(
            onTap: () => Get.toNamed(AppRoutes.EDIT_PROFILE),
            child: Obx(() {
              final user = controller.currentUser.value;
              return Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: p.accent,
                    child: Text(
                      user?.initial ?? 'U',
                      style: context.text.headlineLarge
                          ?.copyWith(color: const Color(0xFF2B1600)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.fullName ?? 'Guest',
                            style: context.text.titleLarge),
                        Text(user?.email ?? '',
                            style: context.text.bodySmall,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Icon(Iconsax.edit_2, size: 20, color: p.brand),
                ],
              );
            }),
          ),
          const SizedBox(height: 16),
          _menu([
            _item(context, 'Trip history', Iconsax.clock,
                AppRoutes.TRIP_HISTORY),
            _item(context, 'Notifications', Iconsax.notification,
                AppRoutes.NOTIFICATIONS),
          ]),
          const SizedBox(height: 16),
          _menu([
            _item(context, 'Settings', Iconsax.setting_2, AppRoutes.SETTINGS),
            _item(context, 'Help', Iconsax.message_question, AppRoutes.HELP),
          ]),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => _logout(context),
            style: OutlinedButton.styleFrom(foregroundColor: p.danger),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Log out?',
      message: 'You will need to log in again to see your tickets.',
      confirmLabel: 'Log out',
      cancelLabel: 'Stay',
    );
    if (confirmed) controller.logout();
  }

  Widget _menu(List<Widget> items) => AppPanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (index, item) in items.indexed) ...[
              if (index > 0) const Divider(indent: 58),
              item,
            ],
          ],
        ),
      );

  Widget _item(
      BuildContext context, String title, IconData icon, String route) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      leading: Icon(icon, color: context.palette.brand),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Get.toNamed(route),
    );
  }
}
