import 'dart:io';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'api_service.dart';

class DownloadService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 2),
      followRedirects: true,
    ),
  );
  final ApiService _apiService = ApiService();

  Future<void> saveVideoToGallery({
    required String url,
    required Map<String, String> headers,
    required String filePrefix,
    void Function(double progress)? onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final filename = '${filePrefix}_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final filePath = '${tempDir.path}/$filename';

    try {
      await _downloadWithOptionalProxy(
        url: url,
        headers: headers,
        savePath: filePath,
        filename: filename,
        onProgress: onProgress,
      );
      await Gal.putVideo(filePath, album: '无痕去水印');
    } finally {
      final f = File(filePath);
      if (await f.exists()) {
        await f.delete();
      }
    }
  }

  Future<int> saveImagesToGallery({
    required List<String> urls,
    required Map<String, String> headers,
    required String filePrefix,
    void Function(double progress)? onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    var saved = 0;

    for (var i = 0; i < urls.length; i++) {
      final url = urls[i];
      final ext = _guessImageExt(url);
      final filename = '${filePrefix}_${DateTime.now().millisecondsSinceEpoch}_$i$ext';
      final filePath = '${tempDir.path}/$filename';

      try {
        await _downloadWithOptionalProxy(
          url: url,
          headers: headers,
          savePath: filePath,
          filename: filename,
          onProgress: (p) => onProgress?.call((i + p) / urls.length),
        );
        await Gal.putImage(filePath, album: '无痕去水印');
        saved++;
      } finally {
        final f = File(filePath);
        if (await f.exists()) {
          await f.delete();
        }
      }
    }
    return saved;
  }

  Future<void> _downloadWithOptionalProxy({
    required String url,
    required Map<String, String> headers,
    required String savePath,
    required String filename,
    void Function(double progress)? onProgress,
  }) async {
    try {
      await _dio.download(
        url,
        savePath,
        options: Options(headers: headers),
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
    } on DioException {
      final useProxy = await _apiService.getUseProxyFallback();
      if (!useProxy) rethrow;

      final proxyUrl = await _apiService.buildProxyUrl(
        targetUrl: url,
        headers: headers,
        filename: filename,
      );
      await _dio.download(
        proxyUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
    }
  }

  String _guessImageExt(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.png')) return '.png';
    if (lower.contains('.webp')) return '.webp';
    return '.jpg';
  }
}
