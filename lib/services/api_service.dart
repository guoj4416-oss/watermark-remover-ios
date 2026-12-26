import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/parse_result.dart';

class ApiResponse {
  final ParseResult result;

  const ApiResponse({required this.result});
}

class ApiService {
  static const _kBaseUrlKey = 'api_base_url';
  static const _kProxyFallbackKey = 'use_proxy_fallback';

  // Published WorkBuddy HTTP service (includes its access sharecode).
  // Change in Settings when switching to another backend.
  static const defaultBaseUrl =
      'https://watermark-api-95905.app.workbuddy.host?sharecode=MRHNJLR27P';
  static const _legacyLanDefault = 'http://192.168.3.106:3000';

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kBaseUrlKey);
    if (saved == null || saved.trim().isEmpty || saved.trim() == _legacyLanDefault) {
      return defaultBaseUrl;
    }
    return saved.trim().replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, url.trim().replaceAll(RegExp(r'/+$'), ''));
  }

  Future<bool> getUseProxyFallback() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kProxyFallbackKey) ?? true;
  }

  Future<void> setUseProxyFallback(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kProxyFallbackKey, value);
  }

  /// Build a request URI from a base URL that may carry platform access query
  /// parameters (e.g. `?sharecode=...` on WorkBuddy published HTTP services).
  Uri _buildUri(String baseUrl, String path, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    final params = <String, String>{...base.queryParameters, ...?query};
    final basePath = base.path.replaceAll(RegExp(r'/+$'), '');
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.port,
      path: '$basePath/$path',
      queryParameters: params.isEmpty ? null : params,
    );
  }

  Future<ApiResponse> parseLink(String inputText, {String provider = 'auto'}) async {
    final baseUrl = await getBaseUrl();
    final uri = _buildUri(baseUrl, 'api/parse');

    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'url': inputText,
            'provider': provider,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200 || body['code'] != 0) {
      throw Exception(body['message']?.toString() ?? '解析失败 (HTTP ${res.statusCode})');
    }

    final result = ParseResult.fromJson(body['data'] as Map<String, dynamic>);
    return ApiResponse(result: result);
  }

  Future<String> buildProxyUrl({
    required String targetUrl,
    required Map<String, String> headers,
    required String filename,
  }) async {
    final baseUrl = await getBaseUrl();
    final query = <String, String>{
      'url': targetUrl,
      'filename': filename,
      if (headers['Referer'] != null) 'referer': headers['Referer']!,
      if (headers['User-Agent'] != null) 'ua': headers['User-Agent']!,
    };
    return _buildUri(baseUrl, 'api/proxy', query).toString();
  }
}
