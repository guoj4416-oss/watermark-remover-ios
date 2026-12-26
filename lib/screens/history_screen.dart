import 'package:flutter/material.dart';
import '../models/parse_result.dart';
import '../services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  final ValueChanged<String> onSelectUrl;

  const HistoryScreen({super.key, required this.onSelectUrl});

  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  final _history = HistoryService();
  List<HistoryItem> _items = [];

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final items = await _history.load();
    if (mounted) setState(() => _items = items);
  }

  Future<void> _clearAll() async {
    await _history.clear();
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('解析历史'),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              onPressed: _clearAll,
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: '清空历史',
            ),
        ],
      ),
      body: _items.isEmpty
          ? const Center(child: Text('暂无解析记录'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = _items[idx];
                return Card(
                  elevation: 0,
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        item.type == 'images' ? Icons.image_outlined : Icons.play_arrow,
                      ),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${item.platform} · ${item.url}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () async {
                        await _history.removeAt(idx);
                        await reload();
                      },
                    ),
                    onTap: () => widget.onSelectUrl(item.url),
                  ),
                );
              },
            ),
    );
  }
}
