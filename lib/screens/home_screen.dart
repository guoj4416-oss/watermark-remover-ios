import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/parse_result.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../services/history_service.dart';
import 'video_preview_page.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onHistoryChanged;

  const HomeScreen({super.key, this.onHistoryChanged});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _api = ApiService();
  final _history = HistoryService();
  final _downloader = DownloadService();

  bool _loading = false;
  bool _downloading = false;
  double _downloadProgress = 0;
  String? _error;
  ParseResult? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> fillAndParse(String url) async {
    _controller.text = url;
    await _parse();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      _showToast('剪贴板为空');
      return;
    }
    setState(() {
      _controller.text = text;
      _error = null;
    });
  }

  Future<void> _parse() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      _showToast('请先粘贴视频或图集链接');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final res = await _api.parseLink(raw);
      await _history.add(
        HistoryItem(
          url: raw,
          platform: res.result.platformLabel,
          title: res.result.title.isEmpty ? raw : res.result.title,
          type: res.result.type,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      widget.onHistoryChanged?.call();

      if (mounted) {
        setState(() => _result = res.result);
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '');
        setState(() {
          if (msg.contains('TimeoutException')) {
            _error = '连接解析服务超时，请到「设置」确认后端服务地址可访问（如同一 Wi-Fi 下 http://192.168.3.106:3000）';
          } else {
            _error = msg;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openVideoPreview(ParseResult result) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VideoPreviewPage(result: result, api: _api),
      ),
    );
  }

  Future<void> _downloadVideo(ParseResult result) async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    try {
      await _downloader.saveVideoToGallery(
        url: result.videoUrl,
        headers: result.headers,
        filePrefix: result.platform,
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      _showToast('已保存到相册「无痕去水印」');
    } catch (e) {
      _showToast('下载失败：$e');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _downloadImages(ParseResult result) async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    try {
      final count = await _downloader.saveImagesToGallery(
        urls: result.images,
        headers: result.headers,
        filePrefix: result.platform,
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      _showToast('已保存 $count 张原图到相册');
    } catch (e) {
      _showToast('保存图片失败：$e');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    _showToast('已复制$label');
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('无痕去水印'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildInputCard(cs),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text('抖音')),
              Chip(label: Text('TikTok')),
              Chip(label: Text('小红书')),
              Chip(label: Text('快手')),
              Chip(label: Text('B站')),
            ],
          ),
          const SizedBox(height: 16),
          if (_error != null) _buildErrorCard(cs, _error!),
          if (_result != null) _buildResultCard(cs, _result!),
          const SizedBox(height: 24),
          Text(
            '提示：本工具仅解析公开网页中的无水印源地址，不存储任何视频或图片。版权归原平台及作者所有。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard(ColorScheme cs) {
    return Card(
      elevation: 0,
      color: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  '粘贴分享文案或网页链接',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: cs.onSurface,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.content_paste, size: 18),
                  label: const Text('粘贴'),
                ),
                if (_controller.text.isNotEmpty)
                  IconButton(
                    onPressed: () => setState(() => _controller.clear()),
                    icon: const Icon(Icons.clear, size: 18),
                    tooltip: '清空',
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 2,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '例如：4.82 复制打开抖音 https://v.douyin.com/...',
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _loading ? null : _parse,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.auto_fix_high),
              label: Text(_loading ? '正在解析…' : '立即去水印解析'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(ColorScheme cs, String message) {
    return Card(
      color: cs.errorContainer,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: cs.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: cs.onErrorContainer)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(ColorScheme cs, ParseResult result) {
    return Card(
      elevation: 0,
      color: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${result.platformLabel} · ${result.isImages ? "图集(${result.images.length})" : "视频"}',
                    style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer),
                  ),
                ),
                const Spacer(),
                Text(
                  result.source == 'upstream' ? '聚合解析' : '直连解析',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (result.cover.isNotEmpty)
              GestureDetector(
                onTap: result.isVideo ? () => _openVideoPreview(result) : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          result.cover,
                          fit: BoxFit.cover,
                          headers: result.headers,
                          errorBuilder: (_, __, ___) => Container(
                            color: cs.surfaceContainerHighest,
                            alignment: Alignment.center,
                            child: const Icon(Icons.broken_image_outlined, size: 36),
                          ),
                        ),
                        if (result.isVideo)
                          Container(
                            color: Colors.black26,
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: Colors.black45,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow,
                                  color: Colors.white, size: 36),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (result.title.isNotEmpty)
              Text(
                result.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            if (result.author.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '作者：${result.author}',
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: _downloadProgress > 0 ? _downloadProgress : null,
              ),
              const SizedBox(height: 4),
              Text(
                '下载中 ${(_downloadProgress * 100).toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 14),
            if (result.isVideo) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openVideoPreview(result),
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('预览视频'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _downloading ? null : () => _downloadVideo(result),
                      icon: const Icon(Icons.download),
                      label: const Text('下载到相册'),
                    ),
                  ),
                ],
              ),
            ],
            if (result.isImages)
              FilledButton.icon(
                onPressed: _downloading ? null : () => _downloadImages(result),
                icon: const Icon(Icons.collections_outlined),
                label: Text('保存全部原图 (${result.images.length} 张)'),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (result.isVideo)
                  OutlinedButton.icon(
                    onPressed: () => _copyText(result.videoUrl, '无水印视频直链'),
                    icon: const Icon(Icons.link, size: 18),
                    label: const Text('复制视频直链'),
                  ),
                if (result.musicUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _copyText(result.musicUrl, '音频直链'),
                    icon: const Icon(Icons.music_note, size: 18),
                    label: const Text('复制背景音乐'),
                  ),
                if (result.title.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _copyText(result.title, '文案'),
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('复制文案'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
