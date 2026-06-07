import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/news_model.dart';

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiValidationException extends ApiException {
  final Map<String, String> fieldErrors;

  const ApiValidationException(super.message, this.fieldErrors);
}

class ApiService {
  // Можно переопределить при сборке:
  //   flutter build apk --release --dart-define=API_BASE_URL=https://example.com
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
  static const storage = FlutterSecureStorage();

  static String messageFromError(Object error) {
    if (error is ApiException) return error.message;

    var message = error.toString().trim();
    message = message.replaceFirst(RegExp(r'^Exception:\s*'), '');
    message = message.replaceFirst(RegExp(r'^ApiException:\s*'), '');

    if (message.contains('ClientException') ||
        message.contains('SocketException') ||
        message.contains('Connection refused') ||
        message.contains('Failed host lookup') ||
        message.contains('XMLHttpRequest error')) {
      return 'Не удалось подключиться к серверу. Проверьте, что бэкенд запущен.';
    }

    if (message.contains('{') ||
        message.contains('Traceback') ||
        message.contains('<html') ||
        message.contains('FormatException')) {
      return 'Произошла ошибка. Попробуйте ещё раз.';
    }

    if (message.isEmpty) {
      return 'Произошла ошибка. Попробуйте ещё раз.';
    }

    return _humanizeMessage(message);
  }

  static Map<String, dynamic>? _decodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  static dynamic _decode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static List<dynamic> _decodeList(String body, String fallback) {
    final decoded = _decode(body);
    if (decoded is List) return decoded;
    throw ApiException(fallback);
  }

  static String _responseMessage(http.Response response, String fallback) {
    final data = _decodeMap(response.body);
    final detail = data?['detail'];

    if (detail is String && detail.trim().isNotEmpty) {
      return _humanizeMessage(detail.trim());
    }

    if (detail is Map) {
      final message = detail['message'];
      if (message is String && message.trim().isNotEmpty) {
        return _humanizeMessage(message.trim());
      }
    }

    if (detail is List && detail.isNotEmpty) {
      return 'Проверьте правильность заполнения полей.';
    }

    switch (response.statusCode) {
      case 400:
        return fallback;
      case 401:
        return 'Неверный логин или пароль.';
      case 403:
        return 'У вас нет доступа к этому действию.';
      case 404:
        return 'Данные не найдены.';
      case 409:
        return 'Такая запись уже существует.';
      case 422:
        return 'Проверьте правильность заполнения полей.';
      case >= 500:
        return 'Сервер временно недоступен. Попробуйте позже.';
      default:
        return fallback;
    }
  }

  static Map<String, String> _fieldErrors(http.Response response) {
    final data = _decodeMap(response.body);
    var rawErrors = data?['field_errors'];
    final detail = data?['detail'];
    if (rawErrors == null && detail is Map) {
      rawErrors = detail['field_errors'];
    }
    if (rawErrors is! Map) return {};

    return rawErrors.map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
  }

  static Never _throwResponse(http.Response response, String fallback) {
    final fieldErrors = _fieldErrors(response);
    if (fieldErrors.isNotEmpty) {
      throw ApiValidationException(
        _responseMessage(response, fallback),
        fieldErrors,
      );
    }
    throw ApiException(_responseMessage(response, fallback));
  }

  static Future<String> _requireToken() async {
    final token = await storage.read(key: "token");
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Войдите в аккаунт, чтобы продолжить.',
      );
    }
    return token;
  }

  static Future<http.Response> _get(
    Uri url, {
    Map<String, String>? headers,
  }) async {
    try {
      return await http.get(url, headers: headers);
    } catch (error) {
      throw ApiException(messageFromError(error));
    }
  }

  static Future<http.Response> _post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    try {
      return await http.post(url, headers: headers, body: body);
    } catch (error) {
      throw ApiException(messageFromError(error));
    }
  }

  static Future<http.Response> _put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    try {
      return await http.put(url, headers: headers, body: body);
    } catch (error) {
      throw ApiException(messageFromError(error));
    }
  }

  static Future<http.Response> _patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    try {
      return await http.patch(url, headers: headers, body: body);
    } catch (error) {
      throw ApiException(messageFromError(error));
    }
  }

  static Future<http.Response> _delete(
    Uri url, {
    Map<String, String>? headers,
  }) async {
    try {
      return await http.delete(url, headers: headers);
    } catch (error) {
      throw ApiException(messageFromError(error));
    }
  }

  static String _humanizeMessage(String message) {
    const replacements = {
      'Invalid email or password':
          'Неверный email или пароль.',
      'Phone not verified': 'Телефон не подтверждён.',
      'Could not validate credentials':
          'Сессия истекла. Войдите заново.',
      'User not found': 'Пользователь не найден.',
      'Invalid or expired code':
          'Код неверный или уже истёк.',
      'Admin only':
          'Это действие доступно только администратору.',
      'Access denied':
          'У вас нет доступа к этим данным.',
      'Not allowed':
          'Это действие недоступно для вашего аккаунта.',
      'Parcel not found': 'Посылка не найдена.',
      'Tracking code already exists':
          'Посылка с таким трек-номером уже есть.',
    };
    return replacements[message] ?? message;
  }

  Future<Map<String, dynamic>> register(
    String username,
    String phone,
    String password,
  ) async {
    final response = await _post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'phone': phone,
        'password': password,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = _decodeMap(response.body) ?? {};
      final token = data["access_token"];
      if (token is String && token.isNotEmpty) {
        await storage.write(key: "token", value: token);
      }
      return data;
    }

    _throwResponse(
      response,
      'Не удалось зарегистрироваться.',
    );
  }

  Future<Map<String, dynamic>> login(String phone, String password) async {
    final response = await _post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = _decodeMap(response.body) ?? {};
      final token = data["access_token"];
      if (token is String && token.isNotEmpty) {
        await storage.write(key: "token", value: token);
      }
      return data;
    }

    _throwResponse(response, 'Неверный номер телефона или пароль.');
  }

  Future<void> verifyPhone(String phone, String code) async {
    final uri = Uri.parse('$baseUrl/auth/verify_code')
        .replace(queryParameters: {'phone': phone, 'code': code});
    final response = await _post(uri,
        headers: {'Content-Type': 'application/json'}, body: '');
    if (response.statusCode != 200) {
      _throwResponse(response, 'Неверный или просроченный код.');
    }
  }

  Future<void> resendVerificationCode(String phone) async {
    final response = await _post(
      Uri.parse('$baseUrl/auth/resend_code'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone}),
    );
    if (response.statusCode != 200) {
      _throwResponse(response, 'Не удалось отправить код.');
    }
  }

  Future<Map<String, dynamic>> getBotInfo() async {
    final response = await _get(Uri.parse('$baseUrl/auth/bot_info'));
    if (response.statusCode == 200) {
      return _decodeMap(response.body) ?? {};
    }
    return {};
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final token = await _requireToken();
    final response = await _get(
      Uri.parse('$baseUrl/auth/me'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return _decodeMap(response.body) ?? {};
    }

    _throwResponse(
      response,
      'Не удалось загрузить профиль.',
    );
  }

  static Future<List<NewsItem>> fetchNews() async {
    final response = await _get(
      Uri.parse('$baseUrl/news/'),
      headers: {"Content-Type": "application/json"},
    );

    if (response.statusCode == 200) {
      final data = _decode(response.body);

      if (data is Map && data.containsKey("news")) {
        return (data["news"] as List)
            .map((item) => NewsItem.fromJson(item))
            .toList();
      }

      if (data is List) {
        return data.map((item) => NewsItem.fromJson(item)).toList();
      }

      return [];
    }

    _throwResponse(
      response,
      'Не удалось загрузить новости.',
    );
  }

  static Future<void> logout(BuildContext context) async {
    await storage.delete(key: "token");
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, "/login");
  }

  static Future<bool> isLoggedIn() async {
    final token = await storage.read(key: "token");
    return token != null;
  }

  Future<Map<String, dynamic>> forgotPassword(String phone) async {
    final res = await _post(
      Uri.parse("$baseUrl/auth/forgot-password"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": phone}),
    );

    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(
      res,
      'Не удалось отправить код восстановления.',
    );
  }

  Future<Map<String, dynamic>> resetPassword(
    String phone,
    String code,
    String newPassword,
  ) async {
    final res = await _post(
      Uri.parse("$baseUrl/auth/reset-password"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "phone": phone,
        "code": code,
        "new_password": newPassword,
      }),
    );

    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось сбросить пароль.');
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final token = await _requireToken();
    final response = await _post(
      Uri.parse("$baseUrl/auth/change-password"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "old_password": oldPassword,
        "new_password": newPassword,
      }),
    );

    if (response.statusCode == 200) return true;
    _throwResponse(
      response,
      'Не удалось изменить пароль.',
    );
  }

  Future<List<dynamic>> fetchParcels() async {
    final token = await _requireToken();
    final response = await _get(
      Uri.parse('$baseUrl/parcels/my'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return _decodeList(
        response.body,
        'Не удалось загрузить посылки.',
      );
    }
    _throwResponse(
      response,
      'Не удалось загрузить посылки.',
    );
  }

  Future<List<dynamic>> fetchAllParcelsAdmin() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/parcels'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(
        res.body,
        'Не удалось загрузить посылки.',
      );
    }
    _throwResponse(
      res,
      'Не удалось загрузить посылки.',
    );
  }

  Future<void> createParcel(
    String tracking,
    String phone,
    int? pickupPointId,
    String note, {
    double? weight,
  }) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/parcels'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'tracking_code': tracking,
        'phone': phone,
        if (pickupPointId != null) 'pickup_point_id': pickupPointId,
        if (weight != null) 'weight': weight,
        'note': note,
      }),
    );

    if (res.statusCode != 201) {
      _throwResponse(res, 'Не удалось создать посылку.');
    }
  }

  Future<void> updateParcel(
    int id,
    String trackingCode,
    String phone,
    String warehouse,
    String note,
    String status,
  ) async {
    final token = await _requireToken();
    final res = await _put(
      Uri.parse('$baseUrl/parcels/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'tracking_code': trackingCode,
        'phone': phone,
        'warehouse': warehouse,
        'note': note,
        'current_status': status,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      _throwResponse(
        res,
        'Не удалось обновить посылку.',
      );
    }
  }

  Future<List<dynamic>> getTrackingEvents(int parcelId) async {
    final token = await _requireToken();
    final response = await _get(
      Uri.parse('$baseUrl/tracking/$parcelId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return _decodeList(
        response.body,
        'Не удалось загрузить историю посылки.',
      );
    }
    _throwResponse(
      response,
      'Не удалось загрузить историю посылки.',
    );
  }

  Future<void> addTracking(int parcelId, String status) async {
    final token = await _requireToken();
    final response = await _post(
      Uri.parse('$baseUrl/tracking/$parcelId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'status': status}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      _throwResponse(
        response,
        'Не удалось добавить этап доставки.',
      );
    }
  }

  Future<List<dynamic>> workerListParcels() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/worker/parcels'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(
        res.body,
        'Не удалось загрузить посылки.',
      );
    }
    _throwResponse(
      res,
      'Не удалось загрузить посылки.',
    );
  }

  Future<List<dynamic>> workerArrivals() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/worker/arrivals'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(
        res.body,
        'Не удалось загрузить поступления.',
      );
    }
    _throwResponse(
      res,
      'Не удалось загрузить поступления.',
    );
  }

  Future<Map<String, dynamic>> workerPlaceParcel(
    String trackingCode,
    String shelfCode,
  ) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/worker/place-parcel'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'tracking_code': trackingCode,
        'shelf_code': shelfCode,
      }),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(
      res,
      'Не удалось разместить посылку.',
    );
  }

  Future<Map<String, dynamic>> workerIssueParcel(String trackingCode) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/worker/issue-parcel'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'tracking_code': trackingCode}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось выдать посылку.');
  }

  Future<Map<String, dynamic>> workerStats() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/worker/stats'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(
      res,
      'Не удалось загрузить статистику.',
    );
  }

  Future<List<dynamic>> listPickupPoints() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/admin/pickup-points'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(
        res.body,
        'Не удалось загрузить пункты выдачи.',
      );
    }
    _throwResponse(
      res,
      'Не удалось загрузить пункты выдачи.',
    );
  }

  Future<Map<String, dynamic>> createPickupPoint({
    required String name,
    String? address,
    String? city,
    String? phone,
  }) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/admin/pickup-points'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'address': address,
        'city': city,
        'phone': phone,
      }),
    );
    if (res.statusCode == 201) return _decodeMap(res.body) ?? {};
    _throwResponse(
      res,
      'Не удалось создать пункт выдачи.',
    );
  }

  Future<Map<String, dynamic>> createWorker({
    required String name,
    required String email,
    required String phone,
    required String password,
    int? pickupPointId,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{
      'username': name,
      'email': email,
      'phone': phone,
      'password': password,
    };
    if (pickupPointId != null) body['pickup_point_id'] = pickupPointId;
    final res = await _post(
      Uri.parse('$baseUrl/admin/workers'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 201) return _decodeMap(res.body) ?? {};
    _throwResponse(
      res,
      'Не удалось создать работника.',
    );
  }

  String parcelQrUrl(int parcelId) => '$baseUrl/parcels/$parcelId/qr';

  Future<List<int>> fetchParcelQrBytes(int parcelId) async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse(parcelQrUrl(parcelId)),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return res.bodyBytes;
    _throwResponse(res, 'Не удалось загрузить QR-код.');
  }


  static Future<Map<String, dynamic>> adminGetStats() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/admin/dashboard/summary'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось загрузить статистику.');
  }

  static Future<List<dynamic>> adminGetActivity({int limit = 20}) async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/admin/dashboard/activity?limit=$limit'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeList(res.body, 'Ошибка активности.');
    _throwResponse(res, 'Не удалось загрузить активность.');
  }

  static Future<List<dynamic>> adminGetParcels({String? q}) async {
    final token = await _requireToken();
    final url = q != null && q.isNotEmpty
        ? '$baseUrl/parcels?q=${Uri.encodeQueryComponent(q)}'
        : '$baseUrl/parcels';
    final res = await _get(Uri.parse(url), headers: {'Authorization': 'Bearer $token'});
    if (res.statusCode == 200) return _decodeList(res.body, 'Не удалось загрузить посылки.');
    _throwResponse(res, 'Не удалось загрузить посылки.');
  }

  static Future<List<dynamic>> getNotifications({int limit = 50}) async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/notifications?limit=$limit'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(res.body, 'Не удалось загрузить уведомления.');
    }
    _throwResponse(res, 'Не удалось загрузить уведомления.');
  }

  static Future<int> getUnreadNotificationsCount() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/notifications/unread-count'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      final data = _decodeMap(res.body) ?? {};
      return (data['count'] as int?) ?? 0;
    }
    return 0;
  }

  static Future<void> markNotificationRead(int id) async {
    final token = await _requireToken();
    await _post(
      Uri.parse('$baseUrl/notifications/$id/read'),
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  static Future<void> markAllNotificationsRead() async {
    final token = await _requireToken();
    await _post(
      Uri.parse('$baseUrl/notifications/read-all'),
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  static Future<List<dynamic>> adminGetUnassignedParcels({int limit = 200}) async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/parcels?unassigned=true&limit=$limit'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(res.body, 'Не удалось загрузить свободные посылки.');
    }
    _throwResponse(res, 'Не удалось загрузить свободные посылки.');
  }

  static Future<void> adminDeleteParcel(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/parcels/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить посылку.');
  }

  static Future<Map<String, dynamic>> adminUpdateParcelStatus(
      int id, String status) async {
    final token = await _requireToken();
    final res = await _put(
      Uri.parse('$baseUrl/parcels/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'status': status}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить статус.');
  }

  static Future<List<dynamic>> adminGetUsers() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/admin/users'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeList(res.body, 'Не удалось загрузить пользователей.');
    _throwResponse(res, 'Не удалось загрузить пользователей.');
  }

  static Future<void> adminDeleteUser(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/admin/users/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить пользователя.');
  }

  static Future<List<dynamic>> adminGetWorkers() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/admin/workers'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeList(res.body, 'Не удалось загрузить сотрудников.');
    _throwResponse(res, 'Не удалось загрузить сотрудников.');
  }

  static Future<void> adminDeleteWorker(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/admin/workers/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить сотрудника.');
  }

  static Future<void> adminDeletePickupPoint(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/admin/pickup-points/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить пункт выдачи.');
  }

  static Future<Map<String, dynamic>> adminCreateNews({
    required String title,
    required String content,
    String? titleKk,
    String? titleEn,
    String? contentKk,
    String? contentEn,
    String? image,
  }) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/news/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'title': title,
        'content': content,
        if (titleKk != null && titleKk.isNotEmpty) 'title_kk': titleKk,
        if (titleEn != null && titleEn.isNotEmpty) 'title_en': titleEn,
        if (contentKk != null && contentKk.isNotEmpty) 'content_kk': contentKk,
        if (contentEn != null && contentEn.isNotEmpty) 'content_en': contentEn,
        if (image != null && image.isNotEmpty) 'image': image,
      }),
    );
    if (res.statusCode == 201) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось создать новость.');
  }

  static Future<void> adminDeleteNews(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/news/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить новость.');
  }

  Future<Map<String, dynamic>> claimParcel(String trackingCode) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/parcels/claim'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'tracking_code': trackingCode}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось добавить посылку.');
  }

  static Future<Map<String, dynamic>> adminImportCsv(List<int> csvBytes, String filename) async {
    final token = await _requireToken();
    final uri = Uri.parse('$baseUrl/parcels/import');

    // multipart/form-data вручную через http.MultipartRequest
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(http.MultipartFile.fromBytes('file', csvBytes, filename: filename));

    try {
      final streamed = await request.send();
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
      _throwResponse(res, 'Не удалось импортировать CSV.');
    } catch (e) {
      throw ApiException(messageFromError(e));
    }
  }

  static Future<List<dynamic>> adminGetShipments() async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/shipments'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) return _decodeList(res.body, 'Не удалось загрузить рейсы.');
    _throwResponse(res, 'Не удалось загрузить рейсы.');
  }

  static Future<Map<String, dynamic>> adminCreateShipment({
    required String name,
    String? origin,
    String? note,
  }) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/shipments'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        if (origin != null && origin.isNotEmpty) 'origin': origin,
        if (note != null && note.isNotEmpty) 'note': note,
      }),
    );
    if (res.statusCode == 201) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось создать рейс.');
  }

  static Future<Map<String, dynamic>> adminUpdateShipmentStatus(int id, String status) async {
    final token = await _requireToken();
    final res = await _patch(
      Uri.parse('$baseUrl/shipments/$id/status'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'status': status}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить статус рейса.');
  }

  static Future<Map<String, dynamic>> adminAddParcelsToShipment(int id, List<String> codes) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/shipments/$id/parcels'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'tracking_codes': codes}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось добавить посылки в рейс.');
  }

  static Future<void> adminDeleteShipment(int id) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/shipments/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить рейс.');
  }

  static Future<Map<String, dynamic>> adminUpdateShipment(
    int id, {
    String? name,
    String? origin,
    String? note,
    String? status,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (origin != null) body['origin'] = origin;
    if (note != null) body['note'] = note;
    if (status != null) body['status'] = status;
    final res = await _put(
      Uri.parse('$baseUrl/shipments/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить рейс.');
  }

  static Future<Map<String, dynamic>> adminUpdateNews(
    int id, {
    required String title,
    required String content,
    String? titleKk,
    String? titleEn,
    String? contentKk,
    String? contentEn,
    String? image,
  }) async {
    final token = await _requireToken();
    final res = await _put(
      Uri.parse('$baseUrl/news/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'title': title,
        'content': content,
        if (titleKk != null) 'title_kk': titleKk,
        if (titleEn != null) 'title_en': titleEn,
        if (contentKk != null) 'content_kk': contentKk,
        if (contentEn != null) 'content_en': contentEn,
        if (image != null) 'image': image,
      }),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить новость.');
  }

  static Future<Map<String, dynamic>> adminUpdateUser(
    int id, {
    String? username,
    String? email,
    String? phone,
    String? password,
    String? role,
    bool? isVerified,
    int? pickupPointId,
    bool clearPickupPoint = false,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};
    if (username != null) body['username'] = username;
    if (email != null) body['email'] = email;
    if (phone != null) body['phone'] = phone;
    if (password != null && password.isNotEmpty) body['password'] = password;
    if (role != null) body['role'] = role;
    if (isVerified != null) body['is_verified'] = isVerified;
    if (clearPickupPoint) {
      body['pickup_point_id'] = null;
    } else if (pickupPointId != null) {
      body['pickup_point_id'] = pickupPointId;
    }
    final res = await _put(
      Uri.parse('$baseUrl/admin/users/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить пользователя.');
  }

  static Future<Map<String, dynamic>> adminUpdateWorker(
    int id, {
    String? username,
    String? email,
    String? phone,
    String? password,
    int? pickupPointId,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};
    if (username != null) body['username'] = username;
    if (email != null) body['email'] = email;
    if (phone != null) body['phone'] = phone;
    if (password != null && password.isNotEmpty) body['password'] = password;
    if (pickupPointId != null) body['pickup_point_id'] = pickupPointId;
    final res = await _put(
      Uri.parse('$baseUrl/admin/workers/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить сотрудника.');
  }

  static Future<Map<String, dynamic>> adminUpdatePickupPoint(
    int id, {
    required String name,
    String? address,
    String? city,
    String? phone,
  }) async {
    final token = await _requireToken();
    final res = await _put(
      Uri.parse('$baseUrl/admin/pickup-points/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'address': address,
        'city': city,
        'phone': phone,
      }),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить пункт выдачи.');
  }

  static Future<Map<String, dynamic>> adminUpdateParcel(
    int id, {
    String? trackingCode,
    String? phone,
    String? warehouse,
    String? note,
    double? weight,
    int? pickupPointId,
    bool clearPickupPoint = false,
    String? status,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{};
    if (trackingCode != null) body['tracking_code'] = trackingCode;
    if (phone != null) body['phone'] = phone;
    if (warehouse != null) body['warehouse'] = warehouse;
    if (note != null) body['note'] = note;
    if (weight != null) body['weight'] = weight;
    if (clearPickupPoint) {
      body['pickup_point_id'] = null;
    } else if (pickupPointId != null) {
      body['pickup_point_id'] = pickupPointId;
    }
    if (status != null) body['status'] = status;
    final res = await _put(
      Uri.parse('$baseUrl/parcels/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить посылку.');
  }

  static Future<Map<String, dynamic>> adminUpdateTrackingEvent(
    int eventId,
    String status,
  ) async {
    final token = await _requireToken();
    final res = await _put(
      Uri.parse('$baseUrl/tracking/event/$eventId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'status': status}),
    );
    if (res.statusCode == 200) return _decodeMap(res.body) ?? {};
    _throwResponse(res, 'Не удалось обновить событие.');
  }

  static Future<void> adminDeleteTrackingEvent(int eventId) async {
    final token = await _requireToken();
    final res = await _delete(
      Uri.parse('$baseUrl/tracking/event/$eventId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 204) _throwResponse(res, 'Не удалось удалить событие.');
  }

  static Future<List<dynamic>> getTrackingByParcel(int parcelId) async {
    final token = await _requireToken();
    final res = await _get(
      Uri.parse('$baseUrl/tracking/$parcelId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return _decodeList(res.body, 'Не удалось загрузить историю.');
    }
    _throwResponse(res, 'Не удалось загрузить историю.');
  }

  static Future<Map<String, dynamic>> adminAddTrackingEvent(
    int parcelId,
    String status,
  ) async {
    final token = await _requireToken();
    final res = await _post(
      Uri.parse('$baseUrl/tracking/$parcelId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'status': status}),
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      return _decodeMap(res.body) ?? {};
    }
    _throwResponse(res, 'Не удалось добавить событие.');
  }
}
