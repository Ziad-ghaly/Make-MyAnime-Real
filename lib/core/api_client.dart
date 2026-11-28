import 'package:dio/dio.dart';

/// The ONE Dio client for the whole app.
///
/// Every service uses [ApiClient.dio]. Base URL, timeouts and headers live
/// here only, never inside a single request.
class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://kitsu.app/api/edge',

      // How long to wait while opening the connection to the server.
      connectTimeout: const Duration(seconds: 10),

      // How long to wait for the server to send the response back.
      receiveTimeout: const Duration(seconds: 15),

      // How long to wait while uploading the request body (POST/PUT).
      sendTimeout: const Duration(seconds: 10),

      // Kitsu speaks JSON:API. Any other Accept header gives 406.
      headers: {
        'Accept': 'application/vnd.api+json',
        'Content-Type': 'application/vnd.api+json',
      },
    ),
  );
}
