import 'dart:convert';

import 'package:http/http.dart' as http;

class FixmateApi {
  static const String _baseUrl = 'https://fixmate.visionvivante.in/api/v1';
  static const Duration _timeout = Duration(seconds: 20);

  static Map<String, dynamic>? _decodeJsonMap(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is Map<String, dynamic>) {
        return data;
      }
      if (data is Map) {
        return data.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return null;
  }

  static Map<String, dynamic> _asStringMap(Map source) {
    return source.map((key, value) => MapEntry(key.toString(), value));
  }

  static String? _readTokenFromMap(Map map) {
    const keys = [
      'token',
      'access_token',
      'accessToken',
      'auth_token',
      'authToken',
      'plain_text_token',
      'plainTextToken',
    ];
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is Map) {
        final nested =
            value['plain_text_token'] ??
            value['plainTextToken'] ??
            value['token'] ??
            value['access_token'] ??
            value['accessToken'];
        if (nested is String && nested.trim().isNotEmpty) {
          return nested.trim();
        }
      }
    }
    return null;
  }

  static String? _extractToken(Map<String, dynamic>? data) {
    if (data == null) return null;
    final dataNode = data['data'];
    if (dataNode is Map) {
      final token = _readTokenFromMap(dataNode);
      if (token != null) return token;
    }
    return _readTokenFromMap(data);
  }

  static Future<OtpSendResult> sendOtp({
    required String phone,
    required String role,
    required String languageCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/otp/send');
    final payload = <String, dynamic>{
      'phone': phone,
      'role': role,
      'language': languageCode,
    };

    try {
      final response = await http
          .post(
            uri,
            headers: const {
              'content-type': 'application/json',
              'accept': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final raw = response.body;
      final data = _decodeJsonMap(raw);
      final success = data?['success'] == true;
      final message =
          data?['message']?.toString() ??
          (success ? 'OTP sent successfully' : 'Unable to send OTP');
      String? devOtp;
      final dataNode = data?['data'];
      if (dataNode is Map) {
        final otpValue = dataNode['__dev_otp'];
        if (otpValue != null) {
          devOtp = otpValue.toString();
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return OtpSendResult(
          success: false,
          message: message,
          devOtp: devOtp,
          raw: raw,
        );
      }

      return OtpSendResult(
        success: success,
        message: message,
        devOtp: devOtp,
        raw: raw,
      );
    } catch (_) {
      return const OtpSendResult(
        success: false,
        message: 'Unable to send OTP. Please try again.',
        devOtp: null,
        raw: '',
      );
    }
  }

  static Future<OtpVerifyResult> verifyOtp({
    required String phone,
    required String otp,
    required String role,
    required String languageCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/otp/verify');
    final payload = <String, dynamic>{
      'phone': phone,
      'otp': otp,
      'role': role,
      'language': languageCode,
    };

    try {
      final response = await http
          .post(
            uri,
            headers: const {
              'content-type': 'application/json',
              'accept': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final raw = response.body;
      final data = _decodeJsonMap(raw);
      final success = data?['success'] == true;
      final message =
          data?['message']?.toString() ??
          (success ? 'OTP verified' : 'Invalid OTP');
      final token = _extractToken(data);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return OtpVerifyResult(
          success: false,
          message: message,
          raw: raw,
          token: token,
        );
      }

      return OtpVerifyResult(
        success: success,
        message: message,
        raw: raw,
        token: token,
      );
    } catch (_) {
      return const OtpVerifyResult(
        success: false,
        message: 'Unable to verify OTP. Please try again.',
        raw: '',
        token: null,
      );
    }
  }

  static Future<AuthUser?> fetchAuthMe({required String token}) async {
    final uri = Uri.parse('$_baseUrl/auth/me');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final raw = response.body;
      final data = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (data?['success'] != true) return null;
      final dataNode = data?['data'];
      if (dataNode is Map) {
        return AuthUser.fromJson(_asStringMap(dataNode));
      }
    } catch (_) {}
    return null;
  }

  static Future<ProviderProfile?> fetchProviderProfile({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/profile');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final raw = response.body;
      final data = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (data?['success'] != true) return null;
      final dataNode = data?['data'];
      if (dataNode is Map) {
        return ProviderProfile.fromJson(_asStringMap(dataNode));
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> updateProfile({
    required String token,
    required Map<String, dynamic> data,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/profile');
    try {
      final response = await http
          .put(
            uri,
            headers: {
              'accept': 'application/json',
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(data),
          )
          .timeout(_timeout);
      final raw = response.body;
      final json = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      return json?['success'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<dynamic>?> getCategories({required String token}) async {
    final uri = Uri.parse('$_baseUrl/customer/categories');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final raw = response.body;
      final data = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (data?['success'] != true) return null;
      final dataNode = data?['data'];
      if (dataNode is List) return dataNode;
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> postJob({
    required String token,
    required Map<String, dynamic> data,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs');
    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        })
        ..fields['input_type'] = data['input_type']?.toString() ?? 'text'
        ..fields['category_id'] = data['category_id']?.toString() ?? ''
        ..fields['title'] = data['title']?.toString() ?? ''
        ..fields['address'] = data['address']?.toString() ?? ''
        ..fields['latitude'] = data['latitude']?.toString() ?? '0.0'
        ..fields['longitude'] = data['longitude']?.toString() ?? '0.0'
        ..fields['budget'] = data['budget']?.toString() ?? '0'
        ..fields['time_preference'] = data['time_preference']?.toString() ?? ''
        ..fields['description'] = data['description']?.toString() ?? '';

      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final json = _decodeJsonMap(response.body);
      if (json?['success'] == true) return json;
    } catch (_) {}
    return null;
  }

  static Future<List<dynamic>?> fetchJobs({required String token}) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final raw = response.body;
      final data = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (data?['success'] != true) return null;

      dynamic dataNode = data?['data'] ?? data?['jobs'];
      if (dataNode is Map) {
        dataNode = dataNode['jobs'] ?? dataNode['data'] ?? dataNode['items'];
      }
      if (dataNode is List) return dataNode;
    } catch (_) {}
    return null;
  }

  static Future<bool> logout({required String token}) async {
    final uri = Uri.parse('$_baseUrl/auth/logout');
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final raw = response.body;
      final data = _decodeJsonMap(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      if (data == null) return true;
      return data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> fetchJobDetails({
    required String token,
    required String uuid,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final data = _decodeJsonMap(response.body);
      if (data?['success'] == true) return data?['data'];
    } catch (_) {}
    return null;
  }

  static Future<bool> cancelJob({
    required String token,
    required String uuid,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/cancel');
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      return data?['success'] == true;
    } catch (_) {}
    return false;
  }

  static Future<List<dynamic>?> fetchQuotes({
    required String token,
    required String uuid,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/quotes'); // ✅ FIXED
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      if (data?['success'] == true) {
        final dataNode = data?['data'];
        if (dataNode is List) return dataNode;
        if (dataNode is Map) {
          return dataNode['bids'] ??
              dataNode['quotes'] ??
              dataNode['data'] ??
              dataNode['items'];
        }
        return data?['quotes'] ?? data?['bids'] ?? data?['data'] ?? [];
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> postQuote({
    required String token,
    required String uuid,
    required double amount,
    String? description,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/quotes'); // ✅ FIXED
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'amount': amount,
              if (description != null) 'description': description,
            }),
          )
          .timeout(_timeout);
      final json = _decodeJsonMap(response.body);
      return json?['success'] == true;
    } catch (_) {}
    return false;
  }

  static Future<bool> acceptQuote({
    required String token,
    required String uuid,
    required String bidId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/customer/jobs/$uuid/quotes/$bidId/accept',
    ); // ✅ FIXED
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      return data?['success'] == true;
    } catch (_) {}
    return false;
  }

  static Future<bool> submitRating({
    required String token,
    required String uuid,
    required int rating,
    required String review,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/rating'); // ✅ FIXED
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'rating': rating, 'review': review}),
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      return data?['success'] == true;
    } catch (_) {}
    return false;
  }

  static Future<bool> addJobImages({
    required String token,
    required String uuid,
    required List<String> imagePaths,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/images');
    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        });
      // ❌ REMOVE THIS LINE:
      // ..fields['_method'] = 'PATCH';

      for (final path in imagePaths) {
        request.files.add(await http.MultipartFile.fromPath('images[]', path));
      }

      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      final json = _decodeJsonMap(response.body);
      return json?['success'] == true || json?['status'] == 'success';
    } catch (_) {}
    return false;
  }

  static Future<Map<String, dynamic>?> fetchTracking({
    required String token,
    required String uuid,
  }) async {
    final uri = Uri.parse('$_baseUrl/jobs/$uuid/tracking');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      if (data?['success'] == true) return data?['data'];
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> initiatePayment({
    required String token,
    required String uuid,
    required String paymentType,
    bool withAddon = false,
    String? addonId,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/payment/initiate');
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'payment_type': paymentType,
              'with_addon': withAddon,
              if (addonId != null) 'addon_id': addonId,
            }),
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      return data; // Return full response because we need payment_id etc
    } catch (_) {}
    return null;
  }

  static Future<bool> verifyPayment({
    required String token,
    required String uuid,
    required Map<String, dynamic> paymentData,
  }) async {
    final uri = Uri.parse('$_baseUrl/customer/jobs/$uuid/payment/verify');
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'accept': 'application/json',
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(paymentData),
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      return data?['success'] == true;
    } catch (_) {}
    return false;
  }

  static Future<List<dynamic>?> fetchAddons({required String token}) async {
    final uri = Uri.parse('$_baseUrl/customer/addons');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      if (data?['success'] == true) return data?['data'];
    } catch (_) {}
    return null;
  }

  static Future<List<dynamic>?> fetchPayments({required String token}) async {
    final uri = Uri.parse('$_baseUrl/customer/payments');
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
      final data = _decodeJsonMap(response.body);
      if (data?['success'] == true) return data?['data'];
    } catch (_) {}
    return null;
  }
}

class OtpSendResult {
  final bool success;
  final String message;
  final String? devOtp;
  final String raw;

  const OtpSendResult({
    required this.success,
    required this.message,
    required this.devOtp,
    required this.raw,
  });
}

class OtpVerifyResult {
  final bool success;
  final String message;
  final String raw;
  final String? token;

  const OtpVerifyResult({
    required this.success,
    required this.message,
    required this.raw,
    required this.token,
  });
}

class AuthUser {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? role;
  final String? language;

  AuthUser({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.role,
    this.language,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'language': language,
    };
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final email = _stringOrNull(json['email']);
    return AuthUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: email,
      role: _stringOrNull(json['role']),
      language: _stringOrNull(json['language']),
    );
  }
}

class ProviderProfile {
  final int? id;
  final String? uuid;
  final String? role;
  final String? name;
  final String? phone;
  final DateTime? phoneVerifiedAt;
  final String? email;
  final DateTime? emailVerifiedAt;
  final String? socialProvider;
  final String? socialId;
  final String? fcmToken;
  final String? language;
  final bool? isActive;
  final DateTime? lastSeenAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  ProviderProfile({
    this.id,
    this.uuid,
    this.role,
    this.name,
    this.phone,
    this.phoneVerifiedAt,
    this.email,
    this.emailVerifiedAt,
    this.socialProvider,
    this.socialId,
    this.fcmToken,
    this.language,
    this.isActive,
    this.lastSeenAt,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'role': role,
      'name': name,
      'phone': phone,
      'phone_verified_at': phoneVerifiedAt?.toIso8601String(),
      'email': email,
      'email_verified_at': emailVerifiedAt?.toIso8601String(),
      'social_provider': socialProvider,
      'social_id': socialId,
      'fcm_token': fcmToken,
      'language': language,
      'is_active': isActive,
      'last_seen_at': lastSeenAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }

  factory ProviderProfile.fromJson(Map<String, dynamic> json) {
    return ProviderProfile(
      id: _intOrNull(json['id']),
      uuid: _stringOrNull(json['uuid']),
      role: _stringOrNull(json['role']),
      name: _stringOrNull(json['name']),
      phone: _stringOrNull(json['phone']),
      phoneVerifiedAt: _parseDateTime(json['phone_verified_at']),
      email: _stringOrNull(json['email']),
      emailVerifiedAt: _parseDateTime(json['email_verified_at']),
      socialProvider: _stringOrNull(json['social_provider']),
      socialId: _stringOrNull(json['social_id']),
      fcmToken: _stringOrNull(json['fcm_token']),
      language: _stringOrNull(json['language']),
      isActive: _boolOrNull(json['is_active']),
      lastSeenAt: _parseDateTime(json['last_seen_at']),
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
      deletedAt: _parseDateTime(json['deleted_at']),
    );
  }
}

String? _stringOrNull(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

int? _intOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  return null;
}

bool? _boolOrNull(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) {
    final normalized = value.toLowerCase().trim();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
  }
  return null;
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}
