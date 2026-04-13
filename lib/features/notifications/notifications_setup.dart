import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/core/state.dart';

class PushNotificationSetupScreen extends StatelessWidget {
  const PushNotificationSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return Obx(() {
      final t = controller.t;
      return Scaffold(
        appBar: AppBar(
          title: Text(t('pushNotifications')),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('pushSetupTitle'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('pushSetupSubtitle'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppThemeColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              value: controller.pushEnabled,
              onChanged: controller.setPushEnabled,
              title: Text(t('pushEnableAll')),
              subtitle: Text(t('pushEnableAllSubtitle')),
            ),
            const Divider(height: 28),
            Text(
              t('notificationPreferences'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              value: controller.pushJobUpdates,
              onChanged: controller.pushEnabled
                  ? controller.setPushJobUpdates
                  : null,
              title: Text(t('pushJobUpdates')),
              subtitle: Text(t('pushJobUpdatesSubtitle')),
            ),
            SwitchListTile(
              value: controller.pushWalletUpdates,
              onChanged: controller.pushEnabled
                  ? controller.setPushWalletUpdates
                  : null,
              title: Text(t('pushWalletUpdates')),
              subtitle: Text(t('pushWalletUpdatesSubtitle')),
            ),
            SwitchListTile(
              value: controller.pushPromotions,
              onChanged: controller.pushEnabled
                  ? controller.setPushPromotions
                  : null,
              title: Text(t('pushPromotions')),
              subtitle: Text(t('pushPromotionsSubtitle')),
            ),
            const SizedBox(height: 12),
            AppButton(
              text: t('saveChanges'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('pushSaved'))),
                );
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            Text(
              t('pushPermissionNote'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppThemeColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('pushPermissionToast'))),
                );
              },
              icon: const Icon(Icons.settings),
              label: Text(t('openSettings')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withOpacity(0.4)),
              ),
            ),
          ],
        ),
      );
    });
  }
}
