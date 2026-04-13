import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:customer_app/features/auth/auth.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/features/customer/customer.dart';
import 'package:customer_app/features/onboarding/onboarding.dart';
import 'package:customer_app/features/splash/splash.dart';
import 'package:customer_app/core/state.dart';
import 'package:customer_app/core/socket_service.dart';
import 'package:customer_app/core/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    
    // Initialize Firebase with error handling
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase initialization failed: $e');
    }

    // Register controllers first
    Get.put(AppController(), permanent: true);
    Get.put(SocketService(), permanent: true);
    final notificationService = Get.put(NotificationService(), permanent: true);
    
    // Initialize Notification Service (wrapped in its own try-catch)
    try {
      await notificationService.init();
    } catch (e) {
      debugPrint('Notification Service initialization failed: $e');
    }

    // Load preferences after services are registered
    final controller = Get.find<AppController>();
    await controller.loadPreferences();

  } catch (e) {
    debugPrint('Critical initialization error: $e');
  }

  runApp(const CustomerApp());
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    return Obx(
      () => GetMaterialApp(
        title: controller.t('appTitle'),
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        locale: controller.locale,
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        home: const CustomerRootGate(),
      ),
    );
  }
}

class CustomerRootGate extends StatefulWidget {
  const CustomerRootGate({super.key});

  @override
  State<CustomerRootGate> createState() => _CustomerRootGateState();
}

class _CustomerRootGateState extends State<CustomerRootGate> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return const SplashScreen();
    }

    final controller = Get.find<AppController>();

    return Obx(() {
      if (!controller.onboardingComplete) {
        return const OnboardingScreen();
      }
      if (!controller.isLoggedIn) {
        return const CustomerLoginScreen();
      }
      return const CustomerHomeScreen();
    });
  }
}
