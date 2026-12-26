class ParseResult {
  final String platform;
  final String type; // 'video' | 'images'
  final String id;
  final String title;
  final String author;
  final String cover;
  final String videoUrl;
  final List<String> images;
  final String musicUrl;
  final int durationMs;
  final Map<String, String> headers;
  final String source; // 'local' | 'upstream'

  const ParseResult({
    required this.platform,
    required this.type,
    required this.id,
    required this.title,
    required this.author,
    required this.cover,
    required this.videoUrl,
    required this.images,
    required this.musicUrl,
    required this.durationMs,
    required this.headers,
    required this.source,
  });

  bool get isVideo => type == 'video' && videoUrl.isNotEmpty;
  bool get isImages => images.isNotEmpty;

  String get platformLabel {
    switch (platform) {
      case 'douyin':
        return '抖音';
      case 'tiktok':
        return 'TikTok';
      case 'xiaohongshu':
        return '小红书';
      case 'kuaishou':
        return '快手';
      case 'bilibili':
        return 'B站';
      case 'upstream':
        return '聚合解析';
      default:
        return '网页视频';
    }
  }

  factory ParseResult.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    final headers = <String, String>{};
    if (rawHeaders is Map) {
      rawHeaders.forEach((k, v) {
        if (v != null) headers[k.toString()] = v.toString();
      });
    }

    return ParseResult(
      platform: (json['platform'] ?? 'generic').toString(),
      type: (json['type'] ?? 'video').toString(),
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      cover: (json['cover'] ?? '').toString(),
      videoUrl: (json['video_url'] ?? '').toString(),
      images: (json['images'] is List)
          ? (json['images'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const [],
      musicUrl: (json['music_url'] ?? '').toString(),
      durationMs: (json['duration'] is num) ? (json['duration'] as num).toInt() : 0,
      headers: headers,
      source: (json['source'] ?? 'local').toString(),
    );
  }
}

class HistoryItem {
  final String url;
  final String platform;
  final String title;
  final String type;
  final int createdAtMs;

  const HistoryItem({
    required this.url,
    required this.platform,
    required this.title,
    required this.type,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => {
        'url': url,
        'platform': platform,
        'title': title,
        'type': type,
        'createdAtMs': createdAtMs,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
        url: (json['url'] ?? '').toString(),
        platform: (json['platform'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        type: (json['type'] ?? 'video').toString(),
        createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      );
}
