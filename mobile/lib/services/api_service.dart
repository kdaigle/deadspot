import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/user.dart';
import '../models/test_result.dart';

/// Custom exception for API errors
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  ApiException(this.message, {this.statusCode, this.data});

  @override
  String toString() => 'ApiException: $message (status: $statusCode)';
}

/// Result query parameters
class ResultQueryParams {
  final double? latitude;
  final double? longitude;
  final double? radiusKm;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? limit;
  final int? offset;
  final String? networkType;
  final String? venueId;

  const ResultQueryParams({
    this.latitude,
    this.longitude,
    this.radiusKm,
    this.startDate,
    this.endDate,
    this.limit,
    this.offset,
    this.networkType,
    this.venueId,
  });

  Map<String, String> toQueryParams() {
    final params = <String, String>{};
    if (latitude != null) params['latitude'] = latitude.toString();
    if (longitude != null) params['longitude'] = longitude.toString();
    if (radiusKm != null) params['radiusKm'] = radiusKm.toString();
    if (startDate != null) params['startDate'] = startDate!.toIso8601String();
    if (endDate != null) params['endDate'] = endDate!.toIso8601String();
    if (limit != null) params['limit'] = limit.toString();
    if (offset != null) params['offset'] = offset.toString();
    if (networkType != null) params['networkType'] = networkType!;
    if (venueId != null) params['venueId'] = venueId!;
    return params;
  }
}

/// API client for Deadspot backend
class ApiService {
  /// Base URL for the API
  static const String _defaultBaseUrl = 'https://api.deadspot.app/v1';

  /// HTTP client
  final http.Client _client;

  /// Base URL for API requests
  final String baseUrl;

  /// Auth token for authenticated requests
  String? _authToken;

  /// Request timeout duration
  final Duration timeout;

  ApiService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 30),
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? _defaultBaseUrl;

  /// Set the authentication token
  void setAuthToken(String? token) {
    _authToken = token;
  }

  /// Get default headers for requests
  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  /// Make a GET request
  Future<dynamic> _get(String endpoint, {Map<String, String>? queryParams}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint').replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers).timeout(timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('No internet connection');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }
  }

  /// Make a POST request
  Future<dynamic> _post(String endpoint, {dynamic body}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _client
          .post(uri, headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('No internet connection');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }
  }

  /// Make a PUT request
  Future<dynamic> _put(String endpoint, {dynamic body}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _client
          .put(uri, headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('No internet connection');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }
  }

  /// Make a DELETE request
  Future<dynamic> _delete(String endpoint) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _client.delete(uri, headers: _headers).timeout(timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('No internet connection');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }
  }

  /// Handle HTTP response
  dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    dynamic data;

    try {
      if (response.body.isNotEmpty) {
        data = jsonDecode(response.body);
      }
    } catch (_) {
      data = response.body;
    }

    if (statusCode >= 200 && statusCode < 300) {
      return data;
    }

    // Handle error responses
    String message;
    if (data is Map && data.containsKey('message')) {
      message = data['message'] as String;
    } else if (data is Map && data.containsKey('error')) {
      message = data['error'] as String;
    } else {
      message = _getErrorMessage(statusCode);
    }

    throw ApiException(message, statusCode: statusCode, data: data);
  }

  /// Get error message for status code
  String _getErrorMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request';
      case 401:
        return 'Unauthorized';
      case 403:
        return 'Forbidden';
      case 404:
        return 'Not found';
      case 409:
        return 'Conflict';
      case 422:
        return 'Validation error';
      case 429:
        return 'Too many requests';
      case 500:
        return 'Internal server error';
      case 502:
        return 'Bad gateway';
      case 503:
        return 'Service unavailable';
      default:
        return 'Unknown error ($statusCode)';
    }
  }

  // ===== User API =====

  /// Create a new user
  Future<User> createUser({
    required String username,
    String? email,
    String? displayName,
  }) async {
    final response = await _post('/users', body: {
      'username': username,
      if (email != null) 'email': email,
      if (displayName != null) 'displayName': displayName,
    });
    return User.fromJson(response as Map<String, dynamic>);
  }

  /// Get user by ID
  Future<User> getUser(String userId) async {
    final response = await _get('/users/$userId');
    return User.fromJson(response as Map<String, dynamic>);
  }

  /// Get current user (authenticated)
  Future<User> getCurrentUser() async {
    final response = await _get('/users/me');
    return User.fromJson(response as Map<String, dynamic>);
  }

  /// Update user profile
  Future<User> updateUser(String userId, {
    String? username,
    String? email,
    String? displayName,
    String? avatarUrl,
    String? preferredUnits,
  }) async {
    final response = await _put('/users/$userId', body: {
      if (username != null) 'username': username,
      if (email != null) 'email': email,
      if (displayName != null) 'displayName': displayName,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (preferredUnits != null) 'preferredUnits': preferredUnits,
    });
    return User.fromJson(response as Map<String, dynamic>);
  }

  /// Get user statistics
  Future<UserStats> getUserStats(String userId) async {
    final response = await _get('/users/$userId/stats');
    return UserStats.fromJson(response as Map<String, dynamic>);
  }

  /// Get user personal bests
  Future<PersonalBests> getUserPersonalBests(String userId) async {
    final response = await _get('/users/$userId/personal-bests');
    return PersonalBests.fromJson(response as Map<String, dynamic>);
  }

  // ===== Test Results API =====

  /// Submit a new test result
  Future<TestResult> submitResult(TestResult result) async {
    final response = await _post('/results', body: result.toJson());
    return TestResult.fromJson(response as Map<String, dynamic>);
  }

  /// Get a specific test result
  Future<TestResult> getResult(String resultId) async {
    final response = await _get('/results/$resultId');
    return TestResult.fromJson(response as Map<String, dynamic>);
  }

  /// Query test results
  Future<List<TestResult>> queryResults(ResultQueryParams params) async {
    final response = await _get('/results', queryParams: params.toQueryParams());
    final results = (response as List<dynamic>)
        .map((json) => TestResult.fromJson(json as Map<String, dynamic>))
        .toList();
    return results;
  }

  /// Get user's test results
  Future<List<TestResult>> getUserResults(String userId, {
    int? limit,
    int? offset,
  }) async {
    final queryParams = <String, String>{};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (offset != null) queryParams['offset'] = offset.toString();

    final response = await _get('/users/$userId/results', queryParams: queryParams);
    final results = (response as List<dynamic>)
        .map((json) => TestResult.fromJson(json as Map<String, dynamic>))
        .toList();
    return results;
  }

  /// Delete a test result
  Future<void> deleteResult(String resultId) async {
    await _delete('/results/$resultId');
  }

  /// Sync multiple results (batch upload)
  Future<List<TestResult>> syncResults(List<TestResult> results) async {
    final response = await _post('/results/sync', body: {
      'results': results.map((r) => r.toJson()).toList(),
    });
    final synced = (response['synced'] as List<dynamic>)
        .map((json) => TestResult.fromJson(json as Map<String, dynamic>))
        .toList();
    return synced;
  }

  // ===== Dead Spots API =====

  /// Get dead spots near a location
  Future<List<TestResult>> getDeadSpotsNearby({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
    int limit = 50,
  }) async {
    final response = await _get('/deadspots/nearby', queryParams: {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'radiusKm': radiusKm.toString(),
      'limit': limit.toString(),
    });
    final results = (response as List<dynamic>)
        .map((json) => TestResult.fromJson(json as Map<String, dynamic>))
        .toList();
    return results;
  }

  // ===== Health Check =====

  /// Check API health
  Future<bool> healthCheck() async {
    try {
      final response = await _get('/health');
      return response['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  /// Dispose the HTTP client
  void dispose() {
    _client.close();
  }
}
