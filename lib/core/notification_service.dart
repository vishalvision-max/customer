import 'dart:developer';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:customer_app/core/state.dart';

class NotificationService extends GetxService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<NotificationService> init() async {
    try {
      // Check if Firebase is initialized before proceeding
      if (Firebase.apps.isEmpty) {
        log('NotificationService: Firebase not initialized. Skipping setup.');
        return this;
      }

      // 2. Request permissions
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        log('User granted notification permission');
        _setupListeners();
        _initializeLocalNotifications();
        getAndRegisterToken();
      } else {
        log('User declined or has not accepted permission');
      }
    } catch (e) {
      log('Error initializing NotificationService: $e');
    }
    return this;
  }

  void _initializeLocalNotifications() {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        log('Notification clicked: ${details.payload}');
        // Handle navigation if needed
      },
    );
  }

  void _setupListeners() {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log('Got a message whilst in the foreground!');
      log('Message data: ${message.data}');

      if (message.notification != null) {
        log('Message also contained a notification: ${message.notification?.title}');
        _showLocalNotification(message);
      }
      
      // Refresh jobs if it's a job update
      final controller = Get.find<AppController>();
      controller.loadJobs();
    });

    // When the app is opened from a notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      log('App opened from notification: ${message.notification?.title}');
      // Navigate to requests tab
    });
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    const androidDetails = AndroidNotificationDetails(
      'fixmate_channel',
      'Fixmate Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      notificationDetails,
      payload: message.data.toString(),
    );
  }

  Future<void> getAndRegisterToken() async {
    try {
      if (Firebase.apps.isEmpty) return;
      String? token = await _messaging.getToken();
      if (token != null) {
        log('FCM Token: $token');
        final controller = Get.find<AppController>();
        if (controller.isLoggedIn) {
          await controller.updateFCMToken(token);
        }
      }
    } catch (e) {
      log('Error getting FCM token: $e');
    }
  }
}
