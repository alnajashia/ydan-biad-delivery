import 'package:dio/dio.dart';

/// Transport contract used by every remote data source.
/// Implementations throw typed `AppException`s — never raw Dio errors.
abstract interface class ApiClient {
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  });

  /// [idempotencyKey]: explicit Idempotency-Key for a creation POST;
  /// when omitted, the implementation mints/reuses one per submission
  /// for backend-protected creation endpoints.
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  });

  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  });

  /// Multipart upload (identity images, attachments) with progress.
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  });
}

/// Result of a conditional GET (`If-None-Match`): either the fresh
/// body with its new ETag, or [notModified] (304) meaning the
/// caller's cached copy is still current.
class ConditionalGetResult {
  const ConditionalGetResult({required this.statusCode, this.data, this.etag});

  final int statusCode;
  final Object? data;
  final String? etag;

  bool get notModified => statusCode == 304;
}

/// Optional [ApiClient] capability: conditional GET for
/// ETag-cached payloads (`GET /api/reference`). Kept separate so
/// plain [ApiClient] fakes/implementations stay valid.
abstract interface class ConditionalGetClient extends ApiClient {
  Future<ConditionalGetResult> getConditional(
    String path, {
    String? ifNoneMatch,
    bool public = false,
    CancelToken? cancelToken,
  });
}
