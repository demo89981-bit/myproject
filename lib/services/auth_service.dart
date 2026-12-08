import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/auth_api.dart';

class AuthService {
  static const String _currentUserKey =
      'current_logged_in_user';

  static const String _currentUserEmailKey =
      'current_user_email';

  static const String _currentUserNameKey =
      'current_user_name';

  static const String _currentUserMobileKey =
      'current_user_mobile';

  static const String _currentUserObjectKey =
      'current_user_object';

  // ==========================================================
  // DIO
  // ==========================================================

  static final Dio _dio = Dio(
    BaseOptions(
      contentType: Headers.jsonContentType,
      responseType: ResponseType.plain,
      connectTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      followRedirects: false,
      maxRedirects: 0,
      validateStatus: (status) {
        return status != null &&
            status >= 200 &&
            status < 400;
      },
    ),
  );

  static final AuthApi _api = AuthApi(_dio);

  static AuthApi get api => _api;

  // ==========================================================
  // COMMON API REQUEST
  // ==========================================================

  static Future<dynamic> request(
      Map<String, dynamic> body,
      ) async {
    return await _request(body);
  }

  static Future<dynamic> _request(
      Map<String, dynamic> body,
      ) async {
    final response = await _api.request(body);

    final status = response.response.statusCode ?? 0;

    // Normal response
    if (status >= 200 && status < 300) {
      return _decode(response.data);
    }

    // Google Apps Script redirect
    if (status >= 300 && status < 400) {
      final location =
      response.response.headers.value('location');

      if (location == null || location.trim().isEmpty) {
        throw Exception(
          'Server redirect location was not received.',
        );
      }

      return await _getRedirectResponse(location);
    }

    throw Exception(
      'Server returned HTTP $status.',
    );
  }

  // ==========================================================
  // GET REDIRECT RESPONSE
  // ==========================================================

  static Future<dynamic> _getRedirectResponse(
      String location,
      ) async {
    final redirectDio = Dio(
      BaseOptions(
        responseType: ResponseType.plain,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        followRedirects: true,
        maxRedirects: 5,
        validateStatus: (status) {
          return status != null &&
              status >= 200 &&
              status < 400;
        },
      ),
    );

    try {
      final response =
      await redirectDio.get<dynamic>(location);

      final status = response.statusCode ?? 0;

      if (status >= 200 && status < 300) {
        return _decode(response.data);
      }

      throw Exception(
        'Could not receive server response. HTTP $status.',
      );
    } on DioException catch (e) {
      throw Exception(
        'Could not receive server response: '
            '${e.message ?? 'Network error'}',
      );
    } finally {
      redirectDio.close();
    }
  }

  // ==========================================================
  // DECODE RESPONSE
  // ==========================================================

  static dynamic _decode(dynamic response) {
    if (response == null) {
      return null;
    }

    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    if (response is String) {
      final text = response.trim();

      if (text.isEmpty) {
        return null;
      }

      try {
        return jsonDecode(text);
      } catch (_) {
        try {
          final cleaned = text.replaceFirst(
            RegExp(r'^\uFEFF'),
            '',
          );

          return jsonDecode(cleaned);
        } catch (_) {
          return null;
        }
      }
    }

    return response;
  }

  // ==========================================================
  // RESPONSE TO MAP
  // ==========================================================

  static Map<String, dynamic> _map(
      dynamic response,
      ) {
    final data = _decode(response);

    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      'Invalid response received from server.',
    );
  }

  // ==========================================================
  // SIGN UP
  // ==========================================================

  static Future<String?> signUp({
    required String name,
    required String email,
    required String mobile,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final response = await _request({
        'action': 'signup',
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'mobile': mobile.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      });

      final data = _map(response);

      if (data['success'] == true) {
        return null;
      }

      return data['message']?.toString() ??
          'Signup failed.';
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return e.toString().replaceFirst(
        'Exception: ',
        '',
      );
    }
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _request({
        'action': 'login',
        'email': email.trim().toLowerCase(),
        'password': password,
      });

      final data = _map(response);

      if (data['success'] != true) {
        return data['message']?.toString() ??
            'Invalid email or password.';
      }

      final user = data['user'];

      if (user is! Map) {
        return 'Invalid user data received from server.';
      }

      await _saveUser(
        Map<String, dynamic>.from(user),
      );

      return null;
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return e.toString().replaceFirst(
        'Exception: ',
        '',
      );
    }
  }

  // ==========================================================
  // SEND EMAIL OTP
  // ==========================================================

  static Future<String?> sendOtp({
    required String email,
  }) async {
    try {
      final response = await _request({
        'action': 'send_otp',
        'email': email.trim().toLowerCase(),
      });

      final data = _map(response);

      if (data['success'] == true) {
        return null;
      }

      return data['message']?.toString() ??
          'Could not send OTP.';
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return e.toString().replaceFirst(
        'Exception: ',
        '',
      );
    }
  }

  // ==========================================================
  // RESET PASSWORD USING EMAIL OTP
  // ==========================================================

  static Future<String?> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await _request({
        'action': 'reset_password',
        'email': email.trim().toLowerCase(),
        'otp': otp.trim(),
        'newPassword': newPassword,
      });

      final data = _map(response);

      if (data['success'] == true) {
        return null;
      }

      return data['message']?.toString() ??
          'Could not reset password.';
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return e.toString().replaceFirst(
        'Exception: ',
        '',
      );
    }
  }

  // ==========================================================
  // CURRENT USER
  // ==========================================================

  static Future<Map<String, dynamic>?>
  currentUser() async {
    final prefs =
    await SharedPreferences.getInstance();

    final raw = prefs.getString(
      _currentUserObjectKey,
    );

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);

        if (decoded is Map) {
          return Map<String, dynamic>.from(
            decoded,
          );
        }
      } catch (_) {}
    }

    final id = prefs.getString(
      _currentUserKey,
    );

    if (id == null || id.isEmpty) {
      return null;
    }

    return {
      'id': id,
      'email': prefs.getString(
        _currentUserEmailKey,
      ) ??
          '',
      'name': prefs.getString(
        _currentUserNameKey,
      ) ??
          '',
      'mobile': prefs.getString(
        _currentUserMobileKey,
      ) ??
          '',
    };
  }

  // ==========================================================
  // IS LOGGED IN
  // ==========================================================

  static Future<bool> isLoggedIn() async {
    final user = await currentUser();

    return user?['id']
        ?.toString()
        .isNotEmpty ==
        true;
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  static Future<void> logout() async {
    final prefs =
    await SharedPreferences.getInstance();

    await prefs.remove(_currentUserKey);
    await prefs.remove(_currentUserEmailKey);
    await prefs.remove(_currentUserNameKey);
    await prefs.remove(_currentUserMobileKey);
    await prefs.remove(_currentUserObjectKey);
  }

  // ==========================================================
  // SAVE USER
  // ==========================================================

  static Future<void> _saveUser(
      Map<String, dynamic> user,
      ) async {
    final prefs =
    await SharedPreferences.getInstance();

    final id = user['id']?.toString() ?? '';
    final email =
        user['email']?.toString() ?? '';
    final name =
        user['name']?.toString() ?? '';
    final mobile =
        user['mobile']?.toString() ?? '';

    if (id.isEmpty) {
      throw Exception(
        'Server did not return a user ID.',
      );
    }

    await prefs.setString(
      _currentUserKey,
      id,
    );

    await prefs.setString(
      _currentUserEmailKey,
      email,
    );

    await prefs.setString(
      _currentUserNameKey,
      name,
    );

    await prefs.setString(
      _currentUserMobileKey,
      mobile,
    );

    await prefs.setString(
      _currentUserObjectKey,
      jsonEncode(user),
    );
  }


  // Save a fresh user object returned by the server.
  static Future<void> saveUserFromServer(
      Map<String, dynamic> user) async {
    await _saveUser(user);
  }

  // ==========================================================
  // DIO ERROR HANDLER
  // ==========================================================

  static String _handleDioError(
      DioException error,
      ) {
    final data = error.response?.data;

    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }

    if (data is String && data.isNotEmpty) {
      try {
        final decoded = jsonDecode(data);

        if (decoded is Map &&
            decoded['message'] != null) {
          return decoded['message'].toString();
        }
      } catch (_) {}
    }

    if (error.type ==
        DioExceptionType.connectionTimeout ||
        error.type ==
            DioExceptionType.sendTimeout ||
        error.type ==
            DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please try again.';
    }

    if (error.type ==
        DioExceptionType.connectionError) {
      return 'Unable to connect to the server. '
          'Check your internet connection.';
    }

    return error.message ??
        'Could not connect to the server.';
  }
}