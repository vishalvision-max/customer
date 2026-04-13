import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/core/fixmate_api.dart';
import 'package:customer_app/core/state.dart';
import 'package:customer_app/core/strings.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:geolocator/geolocator.dart';

final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
bool _googleInitialized = false;

String _languageCode(AppLanguage language) {
  return language == AppLanguage.hi ? 'hi' : 'en';
}

Future<GoogleSignInAccount?> _authenticateWithGoogle() async {
  if (!_googleInitialized) {
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }
  try {
    return await _googleSignIn.authenticate(scopeHint: const ['email']);
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled ||
        e.code == GoogleSignInExceptionCode.interrupted ||
        e.code == GoogleSignInExceptionCode.uiUnavailable) {
      return null;
    }
    rethrow;
  }
}

class _LatLngResult {
  final String? latitude;
  final String? longitude;
  final String? errorKey;

  const _LatLngResult.success({required this.latitude, required this.longitude})
    : errorKey = null;

  const _LatLngResult.error(this.errorKey) : latitude = null, longitude = null;
}

Future<_LatLngResult> _fetchLatLng() async {
  try {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // In some cases, we might want to allow the user to proceed with a default
      // or open settings. For now, we remain strict but could add a fallback.
      return const _LatLngResult.error('locationServicesDisabled');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    if (permission == LocationPermission.denied) {
      return const _LatLngResult.error('locationPermissionDenied');
    }
    if (permission == LocationPermission.deniedForever) {
      return const _LatLngResult.error('locationPermissionDeniedForever');
    }

    // Try to get current position with a timeout
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low, // Use low accuracy for faster login
      timeLimit: const Duration(seconds: 5),
    );
    
    return _LatLngResult.success(
      latitude: position.latitude.toString(),
      longitude: position.longitude.toString(),
    );
  } catch (e) {
    debugPrint('Location fetch error: $e');
    // Fallback for development or if fetch fails but service is on
    return const _LatLngResult.success(
      latitude: "28.6139", // Default to New Delhi for testing if it fails
      longitude: "77.2090",
    );
  }
}

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }
  void _showLocationSettingsDialog(BuildContext context) {
    final controller = Get.find<AppController>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(controller.t('locationServicesDisabled')),
        content: Text(controller.t('locationPermissionDeniedForever')), // Reusing a string or could add new one
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(controller.t('cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            child: Text(controller.t('openSettings')),
          ),
        ],
      ),
    );
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final controller = Get.find<AppController>();
      final GoogleSignInAccount? googleUser = await _authenticateWithGoogle();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }
      // Get user details
      final user = googleUser;
      final email = user.email;
      final name = user.displayName ?? '';
      final photoUrl = user.photoUrl;
      final exists = await controller.checkCustomerExistsByEmail(email);
      if (!exists) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CompleteCustomerProfileScreen(
                email: email,
                name: name,
                photoUrl: photoUrl,
              ),
            ),
          );
        }
      } else {
        final success = await controller.loginCustomerWithGoogle(email);
        if (success && mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(controller.t('loginSuccess'))));
        }
      }
    } catch (e) {
      final controller = Get.find<AppController>();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${controller.t('googleLoginFailed')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  Future<void> _login() async {
    final controller = Get.find<AppController>();
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('fillAllFields'))));
      return;
    }

    setState(() => _isLoading = true);
    final latLng = await _fetchLatLng();
    if (!mounted) return;
    if (latLng.errorKey != null) {
      setState(() => _isLoading = false);
      
      if (latLng.errorKey == 'locationServicesDisabled') {
        _showLocationSettingsDialog(context);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(controller.t(latLng.errorKey!))));
      }
      return;
    }
    final latitude = latLng.latitude!;
    final longitude = latLng.longitude!;
    debugPrint(
      'Login payload -> phone: $phone, latitude: $latitude, longitude: $longitude',
    );

    final otpResult = await FixmateApi.sendOtp(
      phone: phone,
      role: 'customer',
      languageCode: _languageCode(controller.language),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!otpResult.success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(otpResult.message)));
      return;
    }
    final otpToast = otpResult.devOtp != null
        ? 'OTP: ${otpResult.devOtp}'
        : otpResult.message;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(otpToast)));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          flow: AuthFlow.login,
          phone: phone,
          latitude: latitude,
          longitude: longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final isCompact = height < 700;
        final isTiny = height < 620;
        final horizontalPadding = isTiny
            ? 12.0
            : isCompact
            ? 20.0
            : 24.0;
        final verticalPadding = isTiny
            ? 8.0
            : isCompact
            ? 24.0
            : 40.0;
        final topSpacing = isTiny
            ? 8.0
            : isCompact
            ? 20.0
            : 32.0;
        final logoSize = isTiny
            ? 40.0
            : isCompact
            ? 68.0
            : 92.0;
        final logoIconSize = isTiny
            ? 22.0
            : isCompact
            ? 36.0
            : 44.0;
        final logoSpacing = isTiny
            ? 4.0
            : isCompact
            ? 12.0
            : 20.0;
        final subtitleSpacing = isTiny
            ? 0.0
            : isCompact
            ? 4.0
            : 8.0;
        final sectionSpacing = isTiny
            ? 12.0
            : isCompact
            ? 28.0
            : 40.0;
        final fieldSpacing = isTiny
            ? 4.0
            : isCompact
            ? 10.0
            : 14.0;
        final buttonSpacing = isTiny
            ? 6.0
            : isCompact
            ? 12.0
            : 18.0;
        final dividerSpacing = isTiny
            ? 6.0
            : isCompact
            ? 12.0
            : 18.0;
        final socialSpacing = isTiny
            ? 4.0
            : isCompact
            ? 10.0
            : 14.0;

        return Obx(() {
          final t = controller.t;
          final language = controller.language;
          return Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Language Toggle
                  Align(
                    alignment: Alignment.topRight,
                    child: Transform.scale(
                      scale: isTiny ? 0.85 : 1,
                      child: LanguageToggle(
                        value: language,
                        onChanged: controller.setLanguage,
                      ),
                    ),
                  ),
                  SizedBox(height: topSpacing),

                  // Logo and Title
                  Center(
                    child: Container(
                      height: logoSize,
                      width: logoSize,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.handyman,
                        size: logoIconSize,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  SizedBox(height: logoSpacing),
                  Text(
                    t('welcomeCustomer'),
                    textAlign: TextAlign.center,
                    style:
                        (isTiny
                                ? theme.textTheme.titleMedium
                                : isCompact
                                ? theme.textTheme.headlineSmall
                                : theme.textTheme.headlineMedium)
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                  ),
                  if (!isTiny) ...[
                    SizedBox(height: subtitleSpacing),
                    Text(
                      t('loginSubtitleCustomer'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (isCompact
                                  ? theme.textTheme.bodySmall
                                  : theme.textTheme.bodyLarge)
                              ?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.7,
                                ),
                              ),
                    ),
                  ] else
                    SizedBox(height: subtitleSpacing),
                  SizedBox(height: sectionSpacing),

                  // Phone Input
                  PhoneNumberField(
                    label: t('phoneNumber'),
                    hintText: t('enterPhone'),
                    controller: _phoneController,
                    dense: isCompact,
                  ),
                  SizedBox(height: fieldSpacing),
                  // Login Button
                  AppButton(
                    text: t('login'),
                    onPressed: _login,
                    isLoading: _isLoading,
                    compact: isCompact,
                  ),
                  SizedBox(height: buttonSpacing),

                  // Divider
                  Row(
                    children: [
                      Expanded(
                        child: Divider(color: theme.colorScheme.outline),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          t('or'),
                          style:
                              (isTiny
                                      ? theme.textTheme.bodySmall
                                      : theme.textTheme.bodyMedium)
                                  ?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withOpacity(0.6),
                                  ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                  SizedBox(height: dividerSpacing),

                  // Google Sign In Button
                  _buildSocialLoginButton(
                    onPressed: _loginWithGoogle,
                    icon: Icons.g_mobiledata,
                    text: t('continueWithGoogle'),
                    backgroundColor: Colors.white,
                    textColor: theme.colorScheme.onSurface,
                    borderColor: theme.colorScheme.outline,
                    compact: isCompact,
                  ),
                  SizedBox(height: socialSpacing),

                  // Signup Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(t('noAccount'), style: theme.textTheme.bodyMedium),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomerSignupScreen(),
                            ),
                          );
                        },
                        child: Text(
                          t('signup'),
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _buildSocialLoginButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String text,
    required Color backgroundColor,
    required Color textColor,
    Color? borderColor,
    bool compact = false,
  }) {
    final iconSize = compact ? 20.0 : 24.0;
    final gap = compact ? 8.0 : 12.0;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        padding: EdgeInsets.symmetric(vertical: compact ? 12 : 14),
        side: borderColor != null ? BorderSide(color: borderColor) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: iconSize),
          SizedBox(width: gap),
          Text(
            text,
            style: TextStyle(
              fontSize: compact ? 15 : 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerSignupScreen extends StatefulWidget {
  const CustomerSignupScreen({super.key});

  @override
  State<CustomerSignupScreen> createState() => _CustomerSignupScreenState();
}

class _CustomerSignupScreenState extends State<CustomerSignupScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String? _cachedLatitude;
  String? _cachedLongitude;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<_LatLngResult> _resolveLatLng() async {
    if (_cachedLatitude != null && _cachedLongitude != null) {
      return _LatLngResult.success(
        latitude: _cachedLatitude!,
        longitude: _cachedLongitude!,
      );
    }
    final latLng = await _fetchLatLng();
    if (latLng.errorKey == null) {
      _cachedLatitude = latLng.latitude;
      _cachedLongitude = latLng.longitude;
    }
    return latLng;
  }


  Future<void> _signupWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      final GoogleSignInAccount? googleUser = await _authenticateWithGoogle();

      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      // Get user details
      final user = googleUser;
      final email = user.email;
      final name = user.displayName ?? '';
      final photoUrl = user.photoUrl;

      // Navigate to complete profile
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => CompleteCustomerProfileScreen(
              email: email,
              name: name,
              photoUrl: photoUrl,
            ),
          ),
        );
      }
    } catch (e) {
      final controller = Get.find<AppController>();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${controller.t('googleSignupFailed')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showLocationSettingsDialog(BuildContext context) {
    final controller = Get.find<AppController>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(controller.t('locationServicesDisabled')),
        content: Text(controller.t('locationPermissionDeniedForever')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(controller.t('cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            child: Text(controller.t('openSettings')),
          ),
        ],
      ),
    );
  }

  Future<void> _signup() async {
    final controller = Get.find<AppController>();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('fillAllFields'))));
      return;
    }

    setState(() => _isLoading = true);
    final latLng = await _resolveLatLng();
    if (!mounted) return;
    if (latLng.errorKey != null) {
      setState(() => _isLoading = false);
      if (latLng.errorKey == 'locationServicesDisabled') {
        _showLocationSettingsDialog(context);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(controller.t(latLng.errorKey!))));
      }
      return;
    }
    final latitude = latLng.latitude!;
    final longitude = latLng.longitude!;
    debugPrint(
      'Signup payload -> name: $name, phone: $phone, '
      'latitude: $latitude, longitude: $longitude',
    );

    final otpResult = await FixmateApi.sendOtp(
      phone: phone,
      role: 'customer',
      languageCode: _languageCode(controller.language),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!otpResult.success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(otpResult.message)));
      return;
    }
    final otpToast = otpResult.devOtp != null
        ? 'OTP: ${otpResult.devOtp}'
        : otpResult.message;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(otpToast)));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          flow: AuthFlow.signup,
          name: name,
          phone: phone,
          latitude: latitude,
          longitude: longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final isCompact = height < 760;
        final isTiny = height < 680;
        final horizontalPadding = isTiny
            ? 14.0
            : isCompact
            ? 16.0
            : 20.0;
        final verticalPadding = isTiny
            ? 12.0
            : isCompact
            ? 16.0
            : 20.0;
        final headerSpacing = isTiny
            ? 12.0
            : isCompact
            ? 16.0
            : 24.0;
        final fieldSpacing = isTiny
            ? 6.0
            : isCompact
            ? 8.0
            : 12.0;
        final sectionSpacing = isTiny
            ? 12.0
            : isCompact
            ? 16.0
            : 20.0;
        final dividerSpacing = isTiny
            ? 10.0
            : isCompact
            ? 12.0
            : 16.0;
        final googleSpacing = isTiny
            ? 8.0
            : isCompact
            ? 10.0
            : 12.0;
        final toolbarHeight = isTiny
            ? 44.0
            : isCompact
            ? 48.0
            : kToolbarHeight;

        return Obx(() {
          final t = controller.t;
          return Scaffold(
            appBar: AppBar(
              centerTitle: true,
              title: Text(t('createAccount')),
              elevation: 0,
              toolbarHeight: toolbarHeight,
              backgroundColor: Colors.transparent,
              foregroundColor: theme.colorScheme.primary,
            ),
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Text(
                    t('joinAsCustomer'),
                    textAlign: TextAlign.center,
                    style:
                        (isTiny
                                ? theme.textTheme.titleMedium
                                : isCompact
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.headlineSmall)
                            ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (!isTiny) ...[
                    const SizedBox(height: 8),
                    Text(
                      t('signupSubtitleCustomer'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ] else
                    const SizedBox(height: 4),
                  SizedBox(height: headerSpacing),

                  // Form Fields
                  AppTextField(
                    label: t('fullName'),
                    hintText: t('enterName'),
                    icon: Icons.person,
                    controller: _nameController,
                    dense: isCompact,
                  ),
                  SizedBox(height: fieldSpacing),
                  PhoneNumberField(
                    label: t('phoneNumber'),
                    hintText: t('enterPhone'),
                    controller: _phoneController,
                    dense: isCompact,
                  ),
                  SizedBox(height: fieldSpacing),
                  SizedBox(height: sectionSpacing),

                  // Signup Button
                  AppButton(
                    text: t('signup'),
                    onPressed: _signup,
                    isLoading: _isLoading,
                    compact: isCompact,
                  ),
                  SizedBox(height: sectionSpacing),

                  // Divider
                  Row(
                    children: [
                      Expanded(
                        child: Divider(color: theme.colorScheme.outline),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          t('or'),
                          style:
                              (isTiny
                                      ? theme.textTheme.bodySmall
                                      : theme.textTheme.bodyMedium)
                                  ?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withOpacity(0.6),
                                  ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                  SizedBox(height: dividerSpacing),

                  // Google Signup Button
                  OutlinedButton(
                    onPressed: _signupWithGoogle,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        vertical: isTiny ? 10 : (isCompact ? 12 : 14),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.g_mobiledata, size: isTiny ? 20 : 24),
                        SizedBox(width: isTiny ? 8 : 12),
                        Text(
                          t('signupWithGoogle'),
                          style: TextStyle(
                            fontSize: isTiny ? 14 : 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: googleSpacing),

                  // Login Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        t('alreadyHaveAccount'),
                        style: isTiny
                            ? theme.textTheme.bodySmall
                            : theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          t('login'),
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

enum AuthFlow { login, signup }

class OtpVerificationScreen extends StatefulWidget {
  final AuthFlow flow;
  final String phone;
  final String latitude;
  final String longitude;
  final String? name;
  final String? locationName;

  const OtpVerificationScreen({
    super.key,
    required this.flow,
    required this.phone,
    required this.latitude,
    required this.longitude,
    this.name,
    this.locationName,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otpController = TextEditingController();
  bool _isLoading = false;
  late Timer _timer;
  int _secondsRemaining = 60;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    setState(() {
      _canResend = false;
      _secondsRemaining = 60;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        setState(() {
          _canResend = true;
          _timer.cancel();
        });
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    _timer.cancel();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    final controller = Get.find<AppController>();
    setState(() => _isLoading = true);

    final otpResult = await FixmateApi.sendOtp(
      phone: widget.phone,
      role: 'customer',
      languageCode: _languageCode(controller.language),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (otpResult.success) {
      _startTimer();
      final otpToast = otpResult.devOtp != null
          ? 'OTP: ${otpResult.devOtp}'
          : otpResult.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(otpToast)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(otpResult.message)),
      );
    }
  }

  Future<void> _verifyOtp() async {
    final controller = Get.find<AppController>();
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('fillAllFields'))));
      return;
    }

    setState(() => _isLoading = true);

    final verifyResult = await FixmateApi.verifyOtp(
      phone: widget.phone,
      otp: otp,
      role: 'customer',
      languageCode: _languageCode(controller.language),
    );
    if (!mounted) return;
    if (!verifyResult.success) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(verifyResult.message)));
      return;
    }

    debugPrint('Verify OTP response: ${verifyResult.raw}');
    if (verifyResult.token != null && verifyResult.token!.isNotEmpty) {
      await controller.setAuthToken(verifyResult.token!);
    }
    debugPrint(
      'Verify OTP -> flow: ${widget.flow.name}, phone: ${widget.phone}, '
      'otp: $otp, latitude: ${widget.latitude}, longitude: ${widget.longitude}, '
      'name: ${widget.name}, location: ${widget.locationName}',
    );

    String? error;
    if (widget.flow == AuthFlow.signup) {
      error = controller.signupCustomer(
        name: widget.name ?? '',
        phone: widget.phone,
        location: widget.locationName ?? '',
      );
      if (error != null) {
        final loginError = controller.loginCustomerWithPhone(
          phone: widget.phone,
        );
        if (loginError == null) {
          error = null;
        }
      }
    } else {
      error = controller.loginCustomerWithPhone(phone: widget.phone);
      if (error != null) {
        final fallbackName = (widget.name?.trim().isNotEmpty ?? false)
            ? widget.name!.trim()
            : widget.phone;
        final fallbackLocation =
            (widget.locationName?.trim().isNotEmpty ?? false)
            ? widget.locationName!.trim()
            : '';
        error = controller.signupCustomer(
          name: fallbackName,
          phone: widget.phone,
          location: fallbackLocation,
        );
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    if (widget.flow == AuthFlow.signup) {
      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('loginSuccess'))));
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 680;
        final horizontalPadding = isCompact ? 16.0 : 24.0;
        final verticalPadding = isCompact ? 16.0 : 24.0;
        final spacing = isCompact ? 12.0 : 20.0;

        return Obx(() {
          final t = controller.t;
          return Scaffold(
            appBar: AppBar(
              centerTitle: true,
              title: Text(t('verifyOtp')),
              elevation: 0,
            ),
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    t('otpSubtitle', params: {'phone': widget.phone}),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  SizedBox(height: spacing),
                  AppTextField(
                    label: t('otp'),
                    hintText: t('enterOtp'),
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    dense: isCompact,
                  ),
                  SizedBox(height: spacing),
                   AppButton(
                    text: t('verifyOtp'),
                    onPressed: _verifyOtp,
                    isLoading: _isLoading,
                    compact: isCompact,
                  ),
                  SizedBox(height: spacing),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        t('didntReceiveOtp'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                      TextButton(
                        onPressed: _canResend && !_isLoading ? _resendOtp : null,
                        child: Text(
                          _canResend 
                            ? t('resendOtp') 
                            : '${t('resendIn')} $_secondsRemaining' + 's',
                          style: TextStyle(
                            color: _canResend 
                              ? theme.colorScheme.primary 
                              : theme.colorScheme.onSurface.withOpacity(0.4),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

class CompleteCustomerProfileScreen extends StatefulWidget {
  final String? email;
  final String? name;
  final String? photoUrl;

  const CompleteCustomerProfileScreen({
    super.key,
    this.email,
    this.name,
    this.photoUrl,
  });

  @override
  State<CompleteCustomerProfileScreen> createState() =>
      _CompleteCustomerProfileScreenState();
}

class _CompleteCustomerProfileScreenState
    extends State<CompleteCustomerProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.name != null && widget.name!.isNotEmpty) {
      _nameController.text = widget.name!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _completeProfile() async {
    final controller = Get.find<AppController>();

    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('fillAllFields'))));
      return;
    }

    setState(() => _isLoading = true);

    final error = await controller.completeCustomerProfile(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      location: _locationController.text.trim(),
      email: widget.email,
    );

    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(controller.t('profileComplete'))));
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 700;
        final horizontalPadding = isCompact ? 16.0 : 24.0;
        final verticalPadding = isCompact ? 16.0 : 24.0;
        final headerSpacing = isCompact ? 20.0 : 32.0;
        final fieldSpacing = isCompact ? 10.0 : 16.0;
        final sectionSpacing = isCompact ? 20.0 : 32.0;
        final avatarSize = isCompact ? 72.0 : 100.0;
        final avatarIcon = isCompact ? 36.0 : 50.0;
        final toolbarHeight = isCompact ? 48.0 : kToolbarHeight;

        return Obx(() {
          final t = controller.t;
          return Scaffold(
            appBar: AppBar(
              title: Text(t('completeProfile')),
              elevation: 0,
              toolbarHeight: toolbarHeight,
            ),
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      height: avatarSize,
                      width: avatarSize,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child:
                          widget.photoUrl != null && widget.photoUrl!.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                widget.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.person,
                                  size: avatarIcon,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            )
                          : Icon(
                              Icons.person,
                              size: avatarIcon,
                              color: theme.colorScheme.primary,
                            ),
                    ),
                  ),
                  SizedBox(height: headerSpacing),
                  Text(
                    t('tellUsAboutYourself'),
                    style:
                        (isCompact
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.titleMedium)
                            ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('profileCompletionSubtitleCustomer'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    maxLines: isCompact ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: headerSpacing),
                  AppTextField(
                    label: t('fullName'),
                    hintText: t('enterName'),
                    icon: Icons.person,
                    controller: _nameController,
                    dense: isCompact,
                  ),
                  SizedBox(height: fieldSpacing),
                  PhoneNumberField(
                    label: t('phoneNumber'),
                    hintText: t('enterPhone'),
                    controller: _phoneController,
                    dense: isCompact,
                  ),
                  SizedBox(height: fieldSpacing),
                  AppTextField(
                    label: t('location'),
                    hintText: t('enterLocation'),
                    icon: Icons.location_on,
                    controller: _locationController,
                    dense: isCompact,
                  ),
                  SizedBox(height: sectionSpacing),
                  AppButton(
                    text: t('complete'),
                    onPressed: _completeProfile,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}
