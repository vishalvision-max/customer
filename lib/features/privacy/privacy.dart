import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/state.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      return Scaffold(
        appBar: AppBar(title: Text(t('privacyPolicy'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SectionTitle(title: t('privacyDataCollectionTitle')),
            Text(t('privacyDataCollectionBody')),
            const SizedBox(height: 20),
            SectionTitle(title: t('privacyUsageTitle')),
            Text(t('privacyUsageBody')),
            const SizedBox(height: 20),
            SectionTitle(title: t('privacyContactTitle')),
            Text(t('privacyContactBody')),
          ],
        ),
      );
    });
  }
}

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();

    return Obx(() {
      final t = controller.t;
      return Scaffold(
        appBar: AppBar(title: Text(t('termsConditions'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SectionTitle(title: t('termsServiceTitle')),
            Text(t('termsServiceBody')),
            const SizedBox(height: 20),
            SectionTitle(title: t('termsPaymentTitle')),
            Text(t('termsPaymentBody')),
            const SizedBox(height: 20),
            SectionTitle(title: t('termsSafetyTitle')),
            Text(t('termsSafetyBody')),
          ],
        ),
      );
    });
  }
}
