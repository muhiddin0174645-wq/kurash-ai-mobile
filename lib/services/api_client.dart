import 'package:dio/dio.dart';

import '../core/config/server_config_store.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required String baseUrl, String apiKey = ''}) {
    _apiKey = apiKey.trim();
    _dio = Dio(
      BaseOptions(
        baseUrl: ServerConfigStore.normalizeUrl(baseUrl),
        connectTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(minutes: 10),
        receiveTimeout: const Duration(minutes: 5),
        headers: const {'Accept': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_apiKey.isNotEmpty) {
            options.headers['X-API-Key'] = _apiKey;
          }
          handler.next(options);
        },
      ),
    );
  }

  late final Dio _dio;
  String _apiKey = '';

  String get currentBaseUrl => _dio.options.baseUrl;
  String get currentApiKey => _apiKey;

  void updateConnection({required String baseUrl, required String apiKey}) {
    _dio.options.baseUrl = ServerConfigStore.normalizeUrl(baseUrl);
    _apiKey = apiKey.trim();
  }

  ApiException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      return ApiException(data['detail'].toString(), statusCode: status);
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('Server javob berish vaqti tugadi.', statusCode: status);
      case DioExceptionType.connectionError:
        return ApiException(
          'Serverga ulanib bo‘lmadi. Internet va server URL ni tekshiring.',
          statusCode: status,
        );
      case DioExceptionType.badCertificate:
        return ApiException('HTTPS sertifikat xatosi.', statusCode: status);
      case DioExceptionType.cancel:
        return ApiException('So‘rov bekor qilindi.', statusCode: status);
      case DioExceptionType.badResponse:
        if (status == 401 || status == 403) {
          return ApiException('API Key noto‘g‘ri yoki ruxsat yo‘q ($status).', statusCode: status);
        }
        return ApiException('Server xatosi ($status).', statusCode: status);
      default:
        // unknown va dio ning yangi turlari (masalan transformTimeout).
        return ApiException(e.message ?? 'Noma’lum tarmoq xatosi.', statusCode: status);
    }
  }

  Future<Response<T>> _getWithRetry<T>(
    String path, {
    int maxRetries = 2,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await _dio.get<T>(path);
      } on DioException catch (e) {
        final code = e.response?.statusCode ?? 0;
        final transient = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError ||
            code == 502 ||
            code == 503 ||
            code == 504;
        if (!transient || attempt >= maxRetries) rethrow;
        attempt += 1;
        await Future<void>.delayed(Duration(milliseconds: 600 * attempt));
      }
    }
  }

  Future<Map<String, dynamic>> checkServerReady() async {
    try {
      final res = await _getWithRetry<Map<String, dynamic>>('/readyz', maxRetries: 1);
      return res.data ?? {'status': 'ok'};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> uploadVideo({
    required String filePath,
    required String fileName,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/videos/upload',
        data: form,
        onSendProgress: onSendProgress,
      );
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> startAnalysis(String videoId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/analysis/start',
        data: {'video_id': videoId},
      );
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> getAnalysisJob(String jobId) async {
    try {
      final res = await _getWithRetry<Map<String, dynamic>>('/api/analysis/$jobId');
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> parseMotionPrompt({
    required String prompt,
    String? videoId,
    String? eventId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/motion/parse',
        data: {
          'prompt': prompt,
          if (videoId != null) 'video_id': videoId,
          if (eventId != null) 'event_id': eventId,
        },
      );
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> startExport({
    required String videoId,
    required double clipStartSec,
    required double clipEndSec,
    String? eventId,
    double? eventStartSec,
    double? eventEndSec,
    Map<String, dynamic>? motionSpec,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/exports/start',
        data: {
          'video_id': videoId,
          'clip_start_sec': clipStartSec,
          'clip_end_sec': clipEndSec,
          if (eventId != null) 'event_id': eventId,
          if (eventStartSec != null) 'event_start_sec': eventStartSec,
          if (eventEndSec != null) 'event_end_sec': eventEndSec,
          if (motionSpec != null) 'motion_spec': motionSpec,
        },
      );
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> getExportJob(String jobId) async {
    try {
      final res = await _getWithRetry<Map<String, dynamic>>('/api/exports/$jobId');
      return res.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> downloadExportFile(String downloadUrl, String savePath) async {
    try {
      await _dio.download(downloadUrl, savePath);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }
}
