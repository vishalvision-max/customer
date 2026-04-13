import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/features/notifications/notifications_setup.dart';
import 'package:customer_app/core/state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goNext() {
    if (_index < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  void _finish() {
    final controller = Get.find<AppController>();
    controller.completeOnboarding();
  }

  void _openNotificationSetup() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PushNotificationSetupScreen()),
    );
  }

  List<_OnboardingPage> get _pages => const [
        _OnboardingPage(
          icon: Icons.category_outlined,
          titleKey: 'onboardingTitle1',
          subtitleKey: 'onboardingSubtitle1',
        ),
        _OnboardingPage(
          icon: Icons.auto_awesome,
          titleKey: 'onboardingTitle2',
          subtitleKey: 'onboardingSubtitle2',
        ),
        _OnboardingPage(
          icon: Icons.translate,
          titleKey: 'onboardingTitle3',
          subtitleKey: 'onboardingSubtitle3',
        ),
        _OnboardingPage(
          icon: Icons.notifications_active_outlined,
          titleKey: 'onboardingTitle4',
          subtitleKey: 'onboardingSubtitle4',
          isNotifications: true,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return Obx(() {
      final t = controller.t;
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t('appTitle'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: LanguageToggle(
                          value: controller.language,
                          onChanged: controller.setLanguage,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    final page = _pages[index];
                    final isLast = index == _pages.length - 1;
                    return _OnboardingPageView(
                      page: page,
                      isLast: isLast,
                      onOpenNotifications: _openNotificationSetup,
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  children: [
                    _DotsIndicator(count: _pages.length, index: _index),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        TextButton(
                          onPressed: _finish,
                          child: Text(t('skip')),
                        ),
                        const Spacer(),
                        Expanded(
                          child: AppButton(
                            text: _index == _pages.length - 1
                                ? t('getStarted')
                                : t('next'),
                            onPressed: _goNext,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _OnboardingPage {
  final IconData icon;
  final String titleKey;
  final String subtitleKey;
  final bool isNotifications;

  const _OnboardingPage({
    required this.icon,
    required this.titleKey,
    required this.subtitleKey,
    this.isNotifications = false,
  });
}

class _OnboardingPageView extends StatelessWidget {
  final _OnboardingPage page;
  final bool isLast;
  final VoidCallback onOpenNotifications;

  const _OnboardingPageView({
    required this.page,
    required this.isLast,
    required this.onOpenNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final t = controller.t;
    final theme = Theme.of(context);
    final subtitle = t(page.subtitleKey);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 110,
            width: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.15),
                  AppColors.secondary.withOpacity(0.2),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(page.icon, size: 52, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(
            t(page.titleKey),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppThemeColors.textSecondary(context),
              height: 1.4,
            ),
          ),
          if (page.isNotifications) ...[
            const SizedBox(height: 24),
            AppButton(
              text: t('setupNotifications'),
              onPressed: onOpenNotifications,
              compact: true,
            ),
            const SizedBox(height: 8),
            Text(
              t('notificationsTip'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppThemeColors.textSecondary(context),
              ),
            ),
          ],
          if (isLast) const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _DotsIndicator extends StatelessWidget {
  final int count;
  final int index;

  const _DotsIndicator({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 6,
          width: i == index ? 20 : 6,
          decoration: BoxDecoration(
            color: i == index
                ? AppColors.primary
                : AppColors.primary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
