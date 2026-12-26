import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/parse_result.dart';

class HistoryService {
  static const _kHistoryKey = 'parse_link_history';
  static const _maxItems = 100;

  Future<List<HistoryItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHistoryKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(HistoryItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> add(HistoryItem item) async {
    final items = await load();
    items.removeWhere((x) => x.url == item.url);
    items.insert(0, item);
    if (items.length > _maxItems) {
      items.removeRange(_maxItems, items.length);
    }
    await _save(items);
  }

  Future<void> removeAt(int index) async {
    final items = await load();
    if (index >= 0 && index < items.length) {
      items.removeAt(index);
      await _save(items);
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistoryKey);
  }

  Future<void> _save(List<HistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kHistoryKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
