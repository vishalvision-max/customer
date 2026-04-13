import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer_app/core/ai_translator.dart';
import 'package:customer_app/core/fixmate_api.dart';
import 'package:customer_app/core/notification_service.dart';
import 'package:customer_app/core/socket_service.dart';
import 'package:customer_app/core/strings.dart';

// === MODELS ===
enum JobStatus { open, inProgress, completed, rejected }

class Customer {
  final String id;
  final String name;
  final String phone;
  final String location;
  final String? email;
  final DateTime createdAt;

  Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.location,
    this.email,
    required this.createdAt,
  });

  Customer copyWith({
    String? name,
    String? phone,
    String? location,
    String? email,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      email: email ?? this.email,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'location': location,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    final createdAtRaw = json['createdAt'];
    DateTime createdAt;
    if (createdAtRaw is String) {
      createdAt = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    } else if (createdAtRaw is int) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtRaw);
    } else {
      createdAt = DateTime.now();
    }
    final emailRaw = json['email'];
    final email = emailRaw is String && emailRaw.trim().isNotEmpty
        ? emailRaw.trim()
        : null;
    return Customer(
      id: json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      email: email,
      createdAt: createdAt,
    );
  }
}

class Job {
  final String id;
  final String? customerId;
  final String customerName;
  final String title;
  final String description;
  final String location;
  final double requestedAmount;
  final double amount;
  final DateTime date;
  final String timePreference;
  final String? vendorId;
  final String? vendorName;
  final String? categoryName;
  final String? eta;
  final JobStatus status;
  final String? paymentStatus;
  final int bidsCount;

  Job({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.title,
    required this.description,
    required this.location,
    required this.requestedAmount,
    double? amount,
    required this.date,
    required this.timePreference,
    this.vendorId,
    this.vendorName,
    this.categoryName,
    this.eta,
    this.status = JobStatus.open,
    this.paymentStatus,
    this.bidsCount = 0,
  }) : amount = amount ?? requestedAmount;

  Job copyWith({
    String? customerId,
    String? vendorName,
    String? categoryName,
    String? eta,
    JobStatus? status,
    String? paymentStatus,
    int? bidsCount,
    double? amount,
  }) {
    return Job(
      id: id,
      customerId: customerId ?? this.customerId,
      customerName: customerName,
      title: title,
      description: description,
      location: location,
      requestedAmount: requestedAmount,
      amount: amount ?? this.amount,
      date: date,
      timePreference: timePreference,
      vendorId: vendorId ?? this.vendorId,
      vendorName: vendorName ?? this.vendorName,
      categoryName: categoryName ?? this.categoryName,
      eta: eta ?? this.eta,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      bidsCount: bidsCount ?? this.bidsCount,
    );
  }
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime date;
  final bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    this.isRead = false,
  });

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      date: date,
      isRead: isRead ?? this.isRead,
    );
  }
}

class CustomerRating {
  final String id;
  final String jobId;
  final String? vendorId;
  final String vendorName;
  final DateTime date;
  final double rating;

  CustomerRating({
    required this.id,
    required this.jobId,
    required this.vendorId,
    required this.vendorName,
    required this.date,
    required this.rating,
  });
}

// === CONTROLLER / LOGIC ===
class AppController extends GetxController {
  static const String _languageKey = 'app_language';
  static const String _currentCustomerKey = 'current_customer_id';
  static const String _customersKey = 'customers';
  static const String _onboardingKey = 'onboarding_complete';
  static const String _pushEnabledKey = 'push_enabled';
  static const String _pushJobsKey = 'push_jobs';
  static const String _pushWalletKey = 'push_wallet';
  static const String _pushPromotionsKey = 'push_promotions';
  static const String _authTokenKey = 'auth_token';
  static const String _authUserKey = 'auth_user';
  static const String _providerProfileKey = 'provider_profile';
  static const String _authRoleKey = 'auth_role';

  final Rxn<Customer> _currentCustomer = Rxn<Customer>();
  final Rx<AppLanguage> _language = AppLanguage.hi.obs;
  final RxBool _onboardingComplete = false.obs;
  final RxBool _pushEnabled = true.obs;
  final RxBool _pushJobUpdates = true.obs;
  final RxBool _pushWalletUpdates = true.obs;
  final RxBool _pushPromotions = false.obs;
  final Rxn<String> _authToken = Rxn<String>();
  final Rxn<String> _authRole = Rxn<String>();
  final Rxn<AuthUser> _authUser = Rxn<AuthUser>();
  final Rxn<ProviderProfile> _providerProfile = Rxn<ProviderProfile>();
  bool _authRefreshInFlight = false;
  final RxList<dynamic> _apiCategories = <dynamic>[].obs;
  final RxList<dynamic> _addons = <dynamic>[].obs;
  final RxList<dynamic> _payments = <dynamic>[].obs;
  final RxBool isLoadingJobs = false.obs;
  final RxMap<String, bool> _loadingStates = <String, bool>{}.obs;
  Timer? _jobRefreshTimer;
  
  bool isBusy(String key) => _loadingStates[key] ?? false;
  void _setBusy(String key, bool value) => _loadingStates[key] = value;
  final AiTranslator _translator = AiTranslator(
    apiKey: const String.fromEnvironment(
      'DEEPSEEK_API_KEY',
      defaultValue: 'sk-f6275596d8c547f197af158b4f4c8fee',
    ),
    baseUrl: const String.fromEnvironment(
      'AI_BASE_URL',
      defaultValue: 'https://api.deepseek.com/v1',
    ),
    model: const String.fromEnvironment(
      'AI_MODEL',
      defaultValue: 'deepseek-chat',
    ),
    providerLabel: const String.fromEnvironment(
      'AI_PROVIDER_LABEL',
      defaultValue: 'DeepSeek',
    ),
  );
  final RxMap<String, String> _translationCache = <String, String>{}.obs;
  final Set<String> _translationInFlight = <String>{};
  bool _customersLoaded = false;

  final RxList<Customer> _customers = <Customer>[].obs;

  final RxList<Job> _jobs = <Job>[].obs;

  final RxList<NotificationItem> _notifications = <NotificationItem>[].obs;

  final RxList<CustomerRating> _customerRatings = <CustomerRating>[].obs;

  Customer? get currentCustomer => _currentCustomer.value;
  bool get isLoggedIn => _authToken.value != null;
  AppLanguage get language => _language.value;
  Locale get locale => AppStrings.localeFor(_language.value);
  bool get onboardingComplete => _onboardingComplete.value;
  bool get pushEnabled => _pushEnabled.value;
  bool get pushJobUpdates => _pushJobUpdates.value;
  bool get pushWalletUpdates => _pushWalletUpdates.value;
  bool get pushPromotions => _pushPromotions.value;
  String? get authToken => _authToken.value;
  String? get authRole => _authRole.value;
  AuthUser? get authUser => _authUser.value;
  ProviderProfile? get providerProfile => _providerProfile.value;
  List<dynamic> get apiCategories => _apiCategories;
  List<dynamic> get addons => _addons;
  List<dynamic> get payments => _payments;

  List<Customer> get customers => List.unmodifiable(_customers);
  List<Job> get jobs => List.unmodifiable(_jobs);
  List<NotificationItem> get notifications => List.unmodifiable(_notifications);
  List<CustomerRating> get customerRatings =>
      List.unmodifiable(_customerRatings);

  String t(String key, {Map<String, String>? params}) {
    return AppStrings.of(_language.value, key, params: params);
  }

  String translateForUi(String text) {
    final target = _language.value;
    if (text.trim().isEmpty) return text;

    final containsHindi = _containsHindi(text);
    final containsLatin = _containsLatin(text);
    final needsTranslation =
        (target == AppLanguage.hi && containsLatin) ||
        (target == AppLanguage.en && containsHindi);
    if (!needsTranslation) return text;

    final key = _cacheKey(text, target);
    final cached = _translationCache[key];
    if (cached != null) return cached;
    _kickoffTranslation(text, target);
    return t('translating');
  }

  Future<void> loadPreferences() async {
    try {
      await _loadCustomersFromStorage();
      final prefs = await SharedPreferences.getInstance();
      _applyCommonPreferences(prefs);
      _applyAuthPreferences(prefs);
      
      final savedCustomerId = prefs.getString(_currentCustomerKey);
      if (savedCustomerId != null) {
        Customer? customer;
        for (final c in _customers) {
          if (c.id == savedCustomerId) {
            customer = c;
            break;
          }
        }
        if (customer != null) {
          _currentCustomer.value = customer;
        }
      }

      final savedCache = prefs.getString('TRANSLATION_CACHE');
      if (savedCache != null) {
        try {
          final decoded = jsonDecode(savedCache) as Map<String, dynamic>;
          _translationCache.assignAll(decoded.map((k, v) => MapEntry(k, v.toString())));
        } catch (_) {}
      }

      // If we have a token, refresh the context to get latest profile/categories
      if (_authToken.value != null) {
        Get.find<SocketService>().connect(_authToken.value!);
        _initSocketListeners();
        Get.find<NotificationService>().getAndRegisterToken();
        // Don't await this as it may take time, run in background
        refreshAuthContext();
      }
    } on PlatformException {
      // If plugin isn't ready, keep default without crashing.
    } catch (e) {
      debugPrint('Error loading preferences: $e');
    }
  }

  void _persistTranslationCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('TRANSLATION_CACHE', jsonEncode(_translationCache));
  }

  void _applyCommonPreferences(SharedPreferences prefs) {
    final saved = prefs.getString(_languageKey);
    if (saved == AppLanguage.en.name) {
      _language.value = AppLanguage.en;
    } else if (saved == AppLanguage.hi.name) {
      _language.value = AppLanguage.hi;
    }
    final savedOnboarding = prefs.getBool(_onboardingKey);
    if (savedOnboarding != null) {
      _onboardingComplete.value = savedOnboarding;
    }
    final pushEnabled = prefs.getBool(_pushEnabledKey);
    if (pushEnabled != null) {
      _pushEnabled.value = pushEnabled;
    }
    final pushJobs = prefs.getBool(_pushJobsKey);
    if (pushJobs != null) {
      _pushJobUpdates.value = pushJobs;
    }
    final pushWallet = prefs.getBool(_pushWalletKey);
    if (pushWallet != null) {
      _pushWalletUpdates.value = pushWallet;
    }
    final pushPromotions = prefs.getBool(_pushPromotionsKey);
    if (pushPromotions != null) {
      _pushPromotions.value = pushPromotions;
    }
  }

  void _applyAuthPreferences(SharedPreferences prefs) {
    final token = prefs.getString(_authTokenKey);
    if (token != null && token.trim().isNotEmpty) {
      _authToken.value = token;
      debugPrint('✅ Auth token restored from storage: ${token.substring(0, 20)}...');
    } else {
      debugPrint('❌ No auth token found in storage');
    }

    final savedRole = prefs.getString(_authRoleKey);
    if (savedRole != null && savedRole.trim().isNotEmpty) {
      _authRole.value = savedRole;
    }

    final authUserRaw = prefs.getString(_authUserKey);
    final authUserMap = _decodeJsonMap(authUserRaw);
    if (authUserMap != null) {
      final user = AuthUser.fromJson(authUserMap);
      _authUser.value = user;
      if (user.role != null && user.role!.trim().isNotEmpty) {
        _authRole.value = user.role;
      }
    }

    final profileRaw = prefs.getString(_providerProfileKey);
    final profileMap = _decodeJsonMap(profileRaw);
    if (profileMap != null) {
      _providerProfile.value = ProviderProfile.fromJson(profileMap);
    }
  }

  void setLanguage(AppLanguage language) {
    _language.value = language;
    _translationCache.clear();
    _translationCache.refresh();
    _translationInFlight.clear();
    Get.updateLocale(AppStrings.localeFor(language));
    _persistLanguage(language);
  }

  void completeOnboarding() {
    _onboardingComplete.value = true;
    _persistOnboarding();
  }

  Future<void> _persistOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, _onboardingComplete.value);
  }

  void setPushEnabled(bool value) {
    _pushEnabled.value = value;
    _persistPushPreferences();
  }

  void setPushJobUpdates(bool value) {
    _pushJobUpdates.value = value;
    _persistPushPreferences();
  }

  void setPushWalletUpdates(bool value) {
    _pushWalletUpdates.value = value;
    _persistPushPreferences();
  }

  void setPushPromotions(bool value) {
    _pushPromotions.value = value;
    _persistPushPreferences();
  }

  Future<void> _persistPushPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pushEnabledKey, _pushEnabled.value);
    await prefs.setBool(_pushJobsKey, _pushJobUpdates.value);
    await prefs.setBool(_pushWalletKey, _pushWalletUpdates.value);
    await prefs.setBool(_pushPromotionsKey, _pushPromotions.value);
  }

  Future<void> _persistLanguage(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.name);
  }

  // === AUTH ===
  Future<void> setAuthToken(String token) async {
    if (token.trim().isEmpty) return;
    _authToken.value = token;
    // Persist immediately to ensure it's saved
    await _persistAuthToken(token);
    debugPrint('✅ Auth token set and persisted');
    final socket = Get.find<SocketService>();
    socket.connect(token);
    _initSocketListeners();
  }

  void _initSocketListeners() {
    final socket = Get.find<SocketService>();
    
    // Remove old listeners to avoid duplicates
    socket.off('job_status_updated');
    socket.off('job_updated');
    socket.off('new_bid');
    socket.off('job_completed');
    socket.off('job_assigned');
    
    // Add listeners
    socket.on('job_status_updated', (data) {
      log('Real-time Status Update: $data');
      loadJobs();
    });
    socket.on('job_updated', (data) {
      log('Real-time Job Update: $data');
      loadJobs();
    });
    socket.on('job_completed', (data) {
      log('Job Completed: $data');
      loadJobs();
      _addNotification(
        title: t('notifications'),
        message: 'Your job has been completed!',
      );
    });
    socket.on('job_assigned', (data) {
      log('Job Assigned: $data');
      loadJobs();
      _addNotification(
        title: t('notifications'),
        message: 'A vendor has been assigned to your job!',
      );
    });
    socket.on('new_bid', (data) {
      log('New Bid Received: $data');
      loadJobs();
      _addNotification(
        title: t('notifications'),
        message: 'New bid received for your job request!',
      );
    });
  }

  Future<void> refreshAuthContext() async {
    final token = _authToken.value;
    if (token == null || token.trim().isEmpty) return;
    if (_authRefreshInFlight) return;
    _authRefreshInFlight = true;
    try {
      // Parallelize independent fetch calls
      await Future.wait([
        _refreshUserProfile(token),
        loadCategories(),
        loadJobs(),
      ]);
      
      // Connect socket after auth context is refreshed
      Get.find<SocketService>().connect(token);
      
      // Start periodic job refresh (every 30 seconds) as fallback if socket fails
      _startJobRefreshTimer();
    } finally {
      _authRefreshInFlight = false;
    }
  }
  
  void _startJobRefreshTimer() {
    _jobRefreshTimer?.cancel();
    _jobRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_authToken.value != null) {
        loadJobs();
      }
    });
  }
  
  void _stopJobRefreshTimer() {
    _jobRefreshTimer?.cancel();
    _jobRefreshTimer = null;
  }

  Future<void> _refreshUserProfile(String token) async {
    try {
      final results = await Future.wait([
        FixmateApi.fetchAuthMe(token: token),
        FixmateApi.fetchProviderProfile(token: token),
      ]);

      final authUser = results[0] as AuthUser?;
      final profile = results[1] as ProviderProfile?;

      if (authUser != null) {
        _authUser.value = authUser;
        if (authUser.role != null && authUser.role!.trim().isNotEmpty) {
          _authRole.value = authUser.role;
          _persistAuthRole(authUser.role);
        }
        _persistAuthUser(authUser);
      }

      if (profile != null) {
        _providerProfile.value = profile;
        _persistProviderProfile(profile);
        
        // Sync to currentCustomer for the UI
        final existing = _currentCustomer.value;
        final updated = Customer(
          id: profile.uuid ?? existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
          name: profile.name ?? existing?.name ?? '',
          phone: profile.phone ?? existing?.phone ?? '',
          location: existing?.location ?? '',
          email: profile.email ?? existing?.email,
          createdAt: profile.createdAt ?? existing?.createdAt ?? DateTime.now(),
        );
        _currentCustomer.value = updated;
      } else if (authUser != null) {
        // Fallback to AuthUser data if ProviderProfile is null
        final existing = _currentCustomer.value;
        final updated = Customer(
          id: authUser.id,
          name: authUser.name,
          phone: authUser.phone,
          location: existing?.location ?? '',
          email: authUser.email ?? existing?.email,
          createdAt: existing?.createdAt ?? DateTime.now(),
        );
        _currentCustomer.value = updated;
      }
    } catch (_) {}
  }

  Future<void> loadCategories() async {
    final token = _authToken.value;
    if (token == null || token.trim().isEmpty) return;
    try {
      final categories = await FixmateApi.getCategories(token: token);
      if (categories != null) {
        _apiCategories.assignAll(categories);
      }
    } catch (_) {}
  }

  Future<void> loadJobs({bool append = false}) async {
    final token = _authToken.value;
    if (token == null || token.trim().isEmpty) return;
    isLoadingJobs.value = true;
    try {
      final list = await FixmateApi.fetchJobs(token: token);
      if (list != null) {
        final serverJobs = list.map((item) {
          final json = (item is Map && item.containsKey('job')) ? item['job'] : item;
          if (json is! Map) return null;

          final id = json['uuid']?.toString() ?? json['id']?.toString() ?? '';
          final title = json['title']?.toString() ?? json['service_title']?.toString() ?? 'Job Request';
          final desc = json['description_original']?.toString() ?? 
                       json['description_en']?.toString() ?? 
                       json['description']?.toString() ?? 
                       json['desc']?.toString() ?? '';
          final loc = json['address']?.toString() ?? 
                      json['location']?.toString() ?? 
                      json['location_name']?.toString() ?? '';
          final amt = double.tryParse(json['amount']?.toString() ?? json['budget']?.toString() ?? '0') ?? 0;
          final statusStr = json['status']?.toString() ?? 'open';
          final paymentStatus = json['payment_status']?.toString();
          final isCompleted = json['completed_at'] != null;
          final isCancelled = json['cancelled_by'] != null || json['cancellation_reason'] != null;

          JobStatus status = JobStatus.open;
          final s = statusStr.toLowerCase().trim();
          
          if (isCancelled) {
            status = JobStatus.rejected;
          } else if (isCompleted || s == 'completed' || s == 'complete' || s == 'finished' || s == 'finish') {
            status = JobStatus.completed;
          } else if (s == 'in_progress' || s == 'inprogress' || s == 'progress' || 
                     s == 'assigned' || s == 'assign' || s == 'accepted' || s == 'accept') {
            status = JobStatus.inProgress;
          } else if (s == 'rejected' || s == 'reject' || s == 'cancelled' || s == 'cancel' || s == 'closed' || s == 'close') {
            status = JobStatus.rejected;
          } else if (s == 'open' || s == 'pending' || s == 'new') {
            status = JobStatus.open;
          } else {
            // Default to open for unknown statuses, but log for debugging
            log('Unknown job status: $statusStr, defaulting to open');
            status = JobStatus.open;
          }

          final category = json['category'];
          String? categoryName;
          if (category is Map) {
            final targetKey = _language.value == AppLanguage.en ? 'name_en' : 'name_hi';
            categoryName = category[targetKey]?.toString() ?? category['name']?.toString();
          }

          return Job(
            id: id,
            customerId: _currentCustomer.value?.id,
            customerName: _currentCustomer.value?.name ?? 'Me',
            title: title,
            description: desc,
            location: loc,
            requestedAmount: amt,
            date: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
            timePreference: json['time_preference']?.toString() ?? 'Flexible',
            status: status,
            paymentStatus: paymentStatus,
            categoryName: categoryName,
            bidsCount: int.tryParse(json['bids_count']?.toString() ?? '') ?? 0,
          );
        }).whereType<Job>().toList();
        
        if (append) {
          for (final sj in serverJobs) {
            if (!_jobs.any((j) => j.id == sj.id)) {
              _jobs.add(sj);
            }
          }
        } else {
          _jobs.assignAll(serverJobs);
        }
      }
    } catch (_) {
    } finally {
      isLoadingJobs.value = false;
    }
  }

  String? loginCustomerWithPhone({required String phone}) {
    Customer? customer;
    for (final c in _customers) {
      if (c.phone == phone) {
        customer = c;
        break;
      }
    }
    if (customer == null) return t('userNotFound');
    _currentCustomer.value = customer;
    _persistCurrentCustomer(customer.id);
    return null;
  }

  String? signupCustomer({
    required String name,
    required String phone,
    String location = '',
  }) {
    final exists = _customers.any((c) => c.phone == phone);
    if (exists) return t('phoneExists');
    final customer = Customer(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      phone: phone,
      location: location,
      createdAt: DateTime.now(),
    );
    _customers.add(customer);
    _currentCustomer.value = customer;
    _persistCurrentCustomer(customer.id);
    _persistCustomers();
    return null;
  }

  Future<void> updateCustomerProfile({
    required String name,
    required String phone,
    required String location,
  }) async {
    if (_currentCustomer.value == null) return;
    final token = _authToken.value;
    final key = 'update_profile';
    _setBusy(key, true);
    if (token != null) {
      final success = await FixmateApi.updateProfile(
        token: token,
        data: {
          'name': name,
          'phone': phone,
          'location': location,
        },
      );
      if (!success) {
        _setBusy(key, false);
        return;
      }
    }

    final updated = _currentCustomer.value!.copyWith(
      name: name,
      phone: phone,
      location: location,
    );
    final index = _customers.indexWhere((c) => c.id == updated.id);
    if (index != -1) {
      _customers[index] = updated;
    }
    _currentCustomer.value = updated;
    _persistCurrentCustomer(updated.id);
    _persistCustomers();
    _setBusy(key, false);
  }

  Future<void> logoutCustomer() async {
    final token = _authToken.value;
    final key = 'logout';
    _setBusy(key, true);
    if (token != null && token.trim().isNotEmpty) {
      await FixmateApi.logout(token: token);
    }
    _currentCustomer.value = null;
    await _clearCurrentCustomer();
    _clearAuthSession();
    _stopJobRefreshTimer();
    _setBusy(key, false);
  }

  Future<void> updateFCMToken(String token) async {
    final authToken = _authToken.value;
    if (authToken == null) return;
    
    // Check if same token already exists to avoid redundant calls
    if (_providerProfile.value?.fcmToken == token) return;

    try {
      final success = await FixmateApi.updateProfile(
        token: authToken,
        data: {'fcm_token': token},
      );
      if (success) {
        log('FCM token registered successfully');
        // Refresh profile to reflect change
        await _refreshUserProfile(authToken);
      }
    } catch (_) {}
  }

  // === GOOGLE / EMAIL LOGIN ===
  Future<bool> checkCustomerExistsByEmail(String email) async {
    await _ensureCustomersLoaded();
    final normalized = _normalizeEmail(email);
    if (normalized == null) return false;
    return _customers.any(
      (c) => _normalizeEmail(c.email) == normalized,
    );
  }

  Future<bool> loginCustomerWithGoogle(String email) async {
    await _ensureCustomersLoaded();
    final normalized = _normalizeEmail(email);
    if (normalized == null) return false;
    Customer? customer;
    for (final c in _customers) {
      if (_normalizeEmail(c.email) == normalized) {
        customer = c;
        break;
      }
    }
    if (customer == null) return false;
    _currentCustomer.value = customer;
    await _persistCurrentCustomer(customer.id);
    return true;
  }

  Future<String?> completeCustomerProfile({
    required String name,
    required String phone,
    String location = '',
    String? email,
  }) async {
    try {
      await _ensureCustomersLoaded();
      final normalizedEmail = _normalizeEmail(email);
      final existingIndex = normalizedEmail == null
          ? -1
          : _customers.indexWhere(
              (c) => _normalizeEmail(c.email) == normalizedEmail,
            );
      final existing = existingIndex == -1 ? null : _customers[existingIndex];
      final customer = Customer(
        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        phone: phone,
        location: location,
        email: normalizedEmail,
        createdAt: existing?.createdAt ?? DateTime.now(),
      );
      if (existingIndex == -1) {
        _customers.add(customer);
      } else {
        _customers[existingIndex] = customer;
      }
      _currentCustomer.value = customer;
      await _persistCurrentCustomer(customer.id);
      await _persistCustomers();
      return null;
    } catch (e) {
      return 'Failed to complete profile: $e';
    }
  }

  Future<Map<String, dynamic>?> getCustomerByEmail(String email) async {
    await _ensureCustomersLoaded();
    final normalized = _normalizeEmail(email);
    if (normalized == null) return null;
    for (final c in _customers) {
      if (_normalizeEmail(c.email) == normalized) return c.toJson();
    }
    return null;
  }

  // === JOBS ===
  List<Job> customerJobs(String customerId) {
    // For the customer app, we show all jobs in the _jobs list as they all belong to the current user.
    // However, we should still validate that we have a valid customer context
    final currentCustomer = _currentCustomer.value;
    if (currentCustomer == null) {
      return []; // Return empty list if no customer is logged in
    }
    
    // Return all jobs since they're already filtered by the current user's token
    return _jobs.toList();
  }

  List<Job> customerActiveJobs(String customerId) => customerJobs(
    customerId,
  ).where((j) => j.status == JobStatus.open || j.status == JobStatus.inProgress)
      .toList();

  List<Job> customerCompletedJobs(String customerId) => customerJobs(
    customerId,
  ).where((j) => j.status == JobStatus.completed || j.status == JobStatus.rejected)
      .toList();

  Future<bool> createJobRequest({
    required String title,
    required String description,
    required String location,
    double? amount,
    String? timePreference,
    String? categoryId,
    String? latitude,
    String? longitude,
    List<String> imagePaths = const [],
  }) async {
    final token = _authToken.value;
    final resolvedAmount = amount ?? 0;
    final resolvedTime =
        (timePreference != null && timePreference.trim().isNotEmpty)
            ? timePreference.trim()
            : t('flexibleTime');

    if (token != null) {
      final serverId = _resolveServerCategoryId(categoryId ?? 'ac');
      final response = await FixmateApi.postJob(
        token: token,
        data: {
          'input_type': 'text',
          'category_id': serverId,
          'title': title,
          'address': location,
          'latitude': latitude ?? '0.0',
          'longitude': longitude ?? '0.0',
          'budget': resolvedAmount.toString(),
          'time_preference': resolvedTime,
          'description': description,
        },
      );
      
      if (response == null) return false;

      // Try to get the UUID from the server response
      final dataNode = response['data'];
      String? serverUuid;
      if (dataNode is Map) {
        final jobNode = dataNode['job'] ?? dataNode;
        if (jobNode is Map) {
          serverUuid = jobNode['uuid']?.toString() ?? jobNode['id']?.toString();
        }
      }

      // If we have images, upload them now
      if (serverUuid != null && imagePaths.isNotEmpty) {
        try {
          final imageUploadSuccess = await FixmateApi.addJobImages(
            token: token,
            uuid: serverUuid,
            imagePaths: imagePaths,
          );
          if (!imageUploadSuccess) {
            log('Warning: Job created but image upload failed for job $serverUuid');
            // Still return true since job was created successfully
          }
        } catch (e) {
          log('Error uploading images for job $serverUuid: $e');
          // Still return true since job was created successfully
        }
      }

      final activeCustomer = currentCustomer;
      final customerName = activeCustomer?.name ?? t('customer');
      final customerId = activeCustomer?.id;
      
      final newJob = Job(
        id: serverUuid ?? DateTime.now().millisecondsSinceEpoch.toString(),
        customerId: customerId,
        customerName: customerName,
        title: title,
        description: description,
        location: location,
        requestedAmount: resolvedAmount,
        date: DateTime.now(),
        timePreference: resolvedTime,
        status: JobStatus.open,
      );

      _jobs.insert(0, newJob);
      
      // Refresh after a short delay to allow server to propagate, 
      // but only append to avoid clearing the optimistic UI
      Future.delayed(const Duration(seconds: 1), () => loadJobs(append: true));
      
      _addNotification(
        title: t('jobPosted'),
        message: '$title • ${t('requestTitle')}',
      );
      
      return true;
    } else {
      // Offline / No auth logic fallback
      final activeCustomer = currentCustomer;
      final customerName = activeCustomer?.name ?? t('customer');
      final customerId = activeCustomer?.id;
      
      _jobs.insert(
        0,
        Job(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          customerId: customerId,
          customerName: customerName,
          title: title,
          description: description,
          location: location,
          requestedAmount: resolvedAmount,
          date: DateTime.now(),
          timePreference: resolvedTime,
          status: JobStatus.open,
        ),
      );
      
      _addNotification(
        title: t('jobPosted'),
        message: '$title • ${t('requestTitle')}',
      );
      return true;
    }
  }

  CustomerRating? customerRatingForJob(String jobId) {
    for (final rating in _customerRatings) {
      if (rating.jobId == jobId) return rating;
    }
    return null;
  }

  void addCustomerRating({
    required String jobId,
    required String vendorName,
    String? vendorId,
    required double rating,
  }) {
    final entry = CustomerRating(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      jobId: jobId,
      vendorId: vendorId,
      vendorName: vendorName,
      date: DateTime.now(),
      rating: rating,
    );
    final existingIndex =
        _customerRatings.indexWhere((r) => r.jobId == jobId);
    if (existingIndex == -1) {
      _customerRatings.insert(0, entry);
    } else {
      _customerRatings[existingIndex] = entry;
    }
    _addNotification(
      title: t('ratingSubmitted'),
      message: '${entry.vendorName} • ${entry.rating}',
    );
  }

  Future<Map<String, dynamic>?> getJobDetails(String uuid) async {
    final token = _authToken.value;
    if (token == null) return null;
    
    try {
      final result = await FixmateApi.fetchJobDetails(token: token, uuid: uuid);
      return result;
    } catch (e) {
      log('Error fetching job details for $uuid: $e');
      return null;
    }
  }

  Future<bool> cancelJobRequest(String uuid) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    try {
      final success = await FixmateApi.cancelJob(token: token, uuid: uuid);
      if (success) {
        await loadJobs();
      }
      return success;
    } catch (e) {
      log('Error canceling job $uuid: $e');
      return false;
    }
  }

  Future<List<dynamic>?> getJobQuotes(String uuid) async {
    final token = _authToken.value;
    if (token == null) return null;
    
    try {
      final result = await FixmateApi.fetchQuotes(token: token, uuid: uuid);
      return result ?? [];
    } catch (e) {
      log('Error fetching quotes for job $uuid: $e');
      return [];
    }
  }

  Future<bool> submitJobQuote(String uuid, {required double amount, String? description}) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    // Validate amount
    if (amount <= 0) {
      log('Invalid quote amount: $amount');
      return false;
    }
    
    final key = 'submit_quote_$uuid';
    _setBusy(key, true);
    
    try {
      final success = await FixmateApi.postQuote(
        token: token,
        uuid: uuid,
        amount: amount,
        description: description,
      );
      return success;
    } catch (e) {
      log('Error submitting quote for job $uuid: $e');
      return false;
    } finally {
      _setBusy(key, false);
    }
  }

  Future<bool> acceptJobRequest(String uuid, String bidId) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    final key = 'accept_quote_$bidId';
    _setBusy(key, true);
    
    try {
      final success = await FixmateApi.acceptQuote(token: token, uuid: uuid, bidId: bidId);
      if (success) {
        await loadJobs();
      }
      return success;
    } catch (e) {
      log('Error accepting quote $bidId for job $uuid: $e');
      return false;
    } finally {
      _setBusy(key, false);
    }
  }

  Future<bool> submitJobRating(String uuid, {required int rating, required String review}) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    // Validate rating
    if (rating < 1 || rating > 5) {
      log('Invalid rating: $rating');
      return false;
    }
    
    final key = 'submit_rating_$uuid';
    _setBusy(key, true);
    
    try {
      final success = await FixmateApi.submitRating(token: token, uuid: uuid, rating: rating, review: review);
      return success;
    } catch (e) {
      log('Error submitting rating for job $uuid: $e');
      return false;
    } finally {
      _setBusy(key, false);
    }
  }

  Future<bool> addImagesToJob(String uuid, List<String> paths) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    try {
      final success = await FixmateApi.addJobImages(token: token, uuid: uuid, imagePaths: paths);
      return success;
    } catch (e) {
      log('Error adding images to job $uuid: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getJobTracking(String uuid) async {
    final token = _authToken.value;
    if (token == null) return null;
    return await FixmateApi.fetchTracking(token: token, uuid: uuid);
  }

  Future<void> loadAddons() async {
    final token = _authToken.value;
    if (token == null) return;
    
    try {
      final list = await FixmateApi.fetchAddons(token: token);
      if (list != null) {
        _addons.assignAll(list);
      }
    } catch (e) {
      log('Error loading addons: $e');
    }
  }

  Future<void> loadPayments() async {
    final token = _authToken.value;
    if (token == null) return;
    final list = await FixmateApi.fetchPayments(token: token);
    if (list != null) {
      _payments.assignAll(list);
    }
  }

  Future<Map<String, dynamic>?> initiateJobPayment(String uuid, String paymentType, {bool withAddon = false, String? addonId}) async {
    final token = _authToken.value;
    if (token == null) return null;
    
    final key = 'payment_initiate_$uuid';
    _setBusy(key, true);
    
    try {
      final response = await FixmateApi.initiatePayment(
        token: token,
        uuid: uuid,
        paymentType: paymentType,
        withAddon: withAddon,
        addonId: addonId,
      );
      return response;
    } catch (e) {
      log('Error initiating payment for job $uuid: $e');
      return null;
    } finally {
      _setBusy(key, false);
    }
  }

  Future<bool> verifyJobPayment(String uuid, Map<String, dynamic> paymentData) async {
    final token = _authToken.value;
    if (token == null) return false;
    
    final key = 'payment_verify_$uuid';
    _setBusy(key, true);
    
    try {
      final ok = await FixmateApi.verifyPayment(
        token: token,
        uuid: uuid,
        paymentData: paymentData,
      );
      if (ok) {
        await loadJobs(); // Refresh job state to update payment status
      }
      return ok;
    } catch (e) {
      log('Error verifying payment for job $uuid: $e');
      return false;
    } finally {
      _setBusy(key, false);
    }
  }

  void _addNotification({required String title, required String message}) {
    _notifications.insert(
      0,
      NotificationItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        message: message,
        date: DateTime.now(),
      ),
    );
  }

  bool _containsHindi(String text) {
    return RegExp(r'[\u0900-\u097F]').hasMatch(text);
  }

  bool _containsLatin(String text) {
    return RegExp(r'[A-Za-z]').hasMatch(text);
  }

  String _cacheKey(String text, AppLanguage target) {
    return '${target.name}::$text';
  }

  void _kickoffTranslation(String text, AppLanguage target) async {
    if (!_translator.hasKey) return;
    final key = _cacheKey(text, target);
    if (_translationInFlight.contains(key)) return;
    _translationInFlight.add(key);
    try {
      final translated = await _translator.translate(text, target: target);
      if (translated != null && translated.isNotEmpty) {
        _translationCache[key] = translated;
      } else {
        _translationCache[key] = text;
      }
      _translationCache.refresh();
      _persistTranslationCache();
    } catch (_) {
      _translationCache[key] = text;
      _translationCache.refresh();
    } finally {
      _translationInFlight.remove(key);
    }
  }

  String _resolveServerCategoryId(String localId) {
    if (_apiCategories.isEmpty) return '1'; // Default if not loaded
    for (final cat in _apiCategories) {
      if (cat is! Map) continue;
      final serverId = (cat['id'] ?? cat['uuid'])?.toString();
      final slug = (cat['slug'] ?? cat['name'])?.toString().toLowerCase();
      if (slug == localId.toLowerCase() || serverId == localId) {
        return serverId ?? '1';
      }
    }
    return '1';
  }

  Future<void> _persistCurrentCustomer(String customerId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currentCustomerKey, customerId);
    } catch (_) {}
  }

  Future<void> _persistAuthToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_authTokenKey, token);
      debugPrint('✅ Auth token persisted successfully');
    } catch (e) {
      debugPrint('❌ Failed to persist auth token: $e');
    }
  }

  Future<void> _persistAuthUser(AuthUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_authUserKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<void> _persistProviderProfile(ProviderProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_providerProfileKey, jsonEncode(profile.toJson()));
    } catch (_) {}
  }

  Future<void> _persistAuthRole(String? role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (role == null || role.trim().isEmpty) {
        await prefs.remove(_authRoleKey);
      } else {
        await prefs.setString(_authRoleKey, role);
      }
    } catch (_) {}
  }

  Future<void> _clearCurrentCustomer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_currentCustomerKey);
    } catch (_) {}
  }

  void _clearAuthSession() {
    _authToken.value = null;
    _authUser.value = null;
    _providerProfile.value = null;
    _authRole.value = null;
    Get.find<SocketService>().disconnect();
    _clearAuthPreferences();
  }

  Future<void> _clearAuthPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_authTokenKey);
      await prefs.remove(_authUserKey);
      await prefs.remove(_providerProfileKey);
      await prefs.remove(_authRoleKey);
    } catch (_) {}
  }


  Map<String, dynamic>? _decodeJsonMap(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return null;
  }

  String? _normalizeEmail(String? email) {
    if (email == null) return null;
    final normalized = email.trim().toLowerCase();
    return normalized.isEmpty ? null : normalized;
  }

  Future<void> _ensureCustomersLoaded() async {
    if (_customersLoaded) return;
    await _loadCustomersFromStorage();
  }

  Future<void> _loadCustomersFromStorage() async {
    if (_customersLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customersKey);
      if (raw == null || raw.trim().isEmpty) {
        _customersLoaded = true;
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _customersLoaded = true;
        return;
      }
      final loaded = <Customer>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          loaded.add(Customer.fromJson(item));
        } else if (item is Map) {
          loaded.add(
            Customer.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
      if (loaded.isNotEmpty) {
        _customers.assignAll(loaded);
      }
    } catch (_) {
      // Ignore storage errors.
    } finally {
      _customersLoaded = true;
    }
  }

  Future<void> _persistCustomers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = _customers.map((c) => c.toJson()).toList();
      await prefs.setString(_customersKey, jsonEncode(data));
    } catch (_) {
      // Ignore storage errors.
    }
  }
  
  @override
  void onClose() {
    _stopJobRefreshTimer();
    super.onClose();
  }
}
