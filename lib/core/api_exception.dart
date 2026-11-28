import 'dart:convert';

import 'package:dio/dio.dart';

/// Our own error type.
/// The UI never deals with DioException directly, it only gets a clear message.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  /// Converts any DioException into a user-friendly ApiException.
  factory ApiException.fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return const ApiException('Connection timed out. Please try again.');
      case DioExceptionType.sendTimeout:
        return const ApiException('Sending the request took too long.');
      case DioExceptionType.receiveTimeout:
        return const ApiException('The server took too long to respond.');
      case DioExceptionType.transformTimeout:
        return const ApiException('Processing the response took too long.');
      case DioExceptionType.connectionError:
        return const ApiException(
          'No internet connection. Check your network and try again.',
        );
      case DioExceptionType.cancel:
        return const ApiException('Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed (bad certificate).');
      case DioExceptionType.badResponse:
        return ApiException._fromResponse(e.response);
      case DioExceptionType.unknown:
        return const ApiException('Something went wrong. Please try again.');
    }
  }

  /// The server answered with an error status code.
  /// A JSON:API server explains the problem in `errors[0].detail`, so we
  /// show that first, and fall back to a message based on the status code.
  factory ApiException._fromResponse(Response<dynamic>? response) {
    final code = response?.statusCode;
    final detail = _serverDetail(response?.data);
    if (detail != null) return ApiException(detail, statusCode: code);
    return ApiException(_messageForStatus(code), statusCode: code);
  }

  /// Reads `errors[0].detail` (or `title`) from the body, if it is there.
  static String? _serverDetail(dynamic body) {
    try {
      if (body is String && body.isNotEmpty) body = jsonDecode(body);
      if (body is! Map) return null;
      final errors = body['errors'];
      if (errors is! List || errors.isEmpty) return null;
      final first = errors.first;
      if (first is! Map) return null;
      final text = first['detail'] ?? first['title'];
      if (text is String && text.trim().isNotEmpty) return text.trim();
    } catch (_) {
      // The body was not JSON: use the status code message instead.
    }
    return null;
  }

  static String _messageForStatus(int? code) {
    switch (code) {
      case 400:
        return 'Bad request: the app sent a request the server does not understand.';
      case 401:
        return 'Unauthorized. Please log in again.';
      case 403:
        return "You don't have permission to do this.";
      case 404:
        return 'Requested data was not found.';
      case 406:
        return 'Not acceptable: the server cannot send data in the format the app asked for.';
      case 429:
        return 'Too many requests. Slow down a little.';
      case 500:
      case 502:
      case 503:
        return 'Server error. Please try again later.';
      default:
        return 'Unexpected error ($code).';
    }
  }

  @override
  String toString() => message;
}
