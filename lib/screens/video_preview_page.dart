import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/parse_result.dart';
import '../services/api_service.dart';

class VideoPreviewPage extends StatefulWidget {
  final ParseResult result;
  final ApiService api;

  const VideoPreviewPage({
    super.key,
    required this.result,
    required this.api,
  });

  @override
  State<VideoPreviewPage> createState() => _VideoPreviewPageState();
}

class _VideoPreviewPageState extends State<VideoPreviewPage> {
  VideoPlayerController? _controller;
  bool _initializing = true;
  bool _usedProxy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init({bool forceProxy = false}) async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    await _controller?.dispose();
    _controller = null;

    final r = widget.result;
    String url = r.videoUrl;
    Map<String, String> headers = r.headers;
    _usedProxy = forceProxy;

    if (forceProxy) {
      url = await widget.api.buildProxyUrl(
        targetUrl: r.videoUrl,
        headers: r.headers,
        filename: 'preview.mp4',
      );
      headers = const {};
    }

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: headers,
    );
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() {
        _controller = controller;
        _initializing = false;
      });
      await controller.play();
    } catch (e) {
      await controller.dispose();
      if (!forceProxy) {
        // Direct playback blocked by hotlink protection: retry through server proxy.
        await _init(forceProxy: true);
        return;
      }
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = '预览加载失败：$e';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: const Text('视频预览'),
        actions: [
          if (_usedProxy)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text(
                  '代理播放',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: _initializing
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('正在加载视频…'),
                ],
              )
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: cs.error, size: 40),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _init,
                          icon: const Icon(Icons.refresh),
                          label: const Text('重试'),
                        ),
                      ],
                    ),
                  )
                : controller != null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AspectRatio(
                            aspectRatio: controller.value.aspectRatio > 0
                                ? controller.value.aspectRatio
                                : 16 / 9,
                            child: VideoPlayer(controller),
                          ),
                          VideoProgressIndicator(
                            controller,
                            allowScrubbing: true,
                            padding:
                                const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: () {
                                  if (controller.value.isPlaying) {
                                    controller.pause();
                                  } else {
                                    controller.play();
                                  }
                                },
                                icon: Icon(controller.value.isPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_filled),
                                iconSize: 42,
                              ),
                              IconButton(
                                onPressed: () =>
                                    controller.setLooping(!controller.value.isLooping),
                                icon: Icon(controller.value.isLooping
                                    ? Icons.repeat_on
                                    : Icons.repeat),
                              ),
                            ],
                          ),
                          if (widget.result.title.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                widget.result.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                              ),
                            ),
                        ],
                      )
                    : const SizedBox.shrink(),
      ),
    );
  }
}
